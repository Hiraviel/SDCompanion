# ==============================================================================
# Module: core/Win32.ps1
# Purpose: Compiled C# helpers (DPI, CSPRNG, TemplateParser, ClipHistory, Macro)
# ==============================================================================

if (-not ([System.Management.Automation.PSTypeName]'SDTool.NativeMethods').Type) {
    $csharpCode = @"
using System;
using System.Collections.Generic;
using System.Collections.Concurrent;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Net;
using System.Threading.Tasks;
using System.Threading;
using System.Net.NetworkInformation;
using System.Windows.Forms;

namespace SDTool {
    public static class NativeMethods {
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern bool SetProcessWorkingSetSize(IntPtr hProcess, IntPtr dwMinimumWorkingSetSize, IntPtr dwMaximumWorkingSetSize);

        [DllImport("user32.dll")]
        public static extern bool SetProcessDPIAware();
    }

    public sealed class TemplateEntry {
        public string Tag { get; set; }
        public string Alias { get; set; }
        public string Header { get; set; }
        public string Body { get; set; }
        public string[] Lines { get; set; }
    }

    public static class TemplateParser {
        private static readonly Regex BlockRegex = new Regex(
            @"(?m)^.*?\[(0?[1-9]|10|OUTAGE)(?:\|([^\]\r\n]+))?\]\s*([^\r\n]*)\r?\n([\s\S]*?)(?=^.*?\[(?:0?[1-9]|10|OUTAGE)(?:\|[^\]\r\n]+)?\]|\Z)",
            RegexOptions.Compiled
        );
        private static readonly Regex HeaderTrimRegex = new Regex(@"^[\*\s#\\-]+|[\*\s#\\-]+$", RegexOptions.Compiled);
        private static readonly Regex UnescapeRegex = new Regex(@"\\([*\[\]_#&])", RegexOptions.Compiled);
        private static readonly char[] LineSplitChars = new char[] { '\r', '\n' };

        public static List<TemplateEntry> Parse(string rawText) {
            var results = new List<TemplateEntry>();
            if (string.IsNullOrEmpty(rawText)) return results;

            MatchCollection matches = BlockRegex.Matches(rawText);
            foreach (Match m in matches) {
                string tag = m.Groups[1].Value.ToUpperInvariant().Trim();
                string alias = m.Groups[2].Success ? m.Groups[2].Value.Trim() : string.Empty;
                if (alias.Length > 7) alias = alias.Substring(0, 7);

                string rawHeader = m.Groups[3].Value.Trim();
                string cleanHeader = HeaderTrimRegex.Replace(rawHeader, string.Empty);

                string body = m.Groups[4].Value.Replace("&#x09;", "\t");
                body = UnescapeRegex.Replace(body, "$1");

                string[] split = body.Split(LineSplitChars, StringSplitOptions.RemoveEmptyEntries);
                var lines = new List<string>(split.Length);
                for (int i = 0; i < split.Length; i++) {
                    string trimmed = split[i].Trim();
                    if (trimmed.Length > 0) lines.Add(trimmed);
                }

                results.Add(new TemplateEntry {
                    Tag = tag,
                    Alias = alias,
                    Header = cleanHeader,
                    Body = string.Join("\r\n", lines),
                    Lines = lines.ToArray()
                });
            }
            return results;
        }
    }

    public sealed class HistoryEntry {
        public string Label { get; set; }
        public string Preview { get; set; }
        public string Text { get; set; }
        public string[] Lines { get; set; }
        public bool IsHtml { get; set; }
    }

    public static class ClipboardHistory {
        private const int MaxItems = 5;
        private static readonly List<HistoryEntry> items = new List<HistoryEntry>(MaxItems);

        public static void Add(string label, string text, string[] lines, bool isHtml) {
            if (string.IsNullOrEmpty(text)) return;

            for (int i = items.Count - 1; i >= 0; i--) {
                if (string.Equals(items[i].Text, text, StringComparison.Ordinal)) {
                    items.RemoveAt(i);
                }
            }

            string oneLine = text.Replace("\r", " ").Replace("\n", " ").Trim();
            while (oneLine.Contains("  ")) oneLine = oneLine.Replace("  ", " ");
            if (oneLine.Length > 38) oneLine = oneLine.Substring(0, 35) + "...";

            items.Insert(0, new HistoryEntry {
                Label = string.IsNullOrEmpty(label) ? "Copy" : label,
                Preview = oneLine,
                Text = text,
                Lines = lines,
                IsHtml = isHtml
            });

            if (items.Count > MaxItems) {
                items.RemoveRange(MaxItems, items.Count - MaxItems);
            }
        }

        public static HistoryEntry[] GetAll() { return items.ToArray(); }
        public static int Count { get { return items.Count; } }
        public static void Clear() { items.Clear(); }
    }

    public static class PasswordGenerator {
        private static readonly RandomNumberGenerator rng = RandomNumberGenerator.Create();
        private static readonly char[] upperLetters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".ToCharArray();
        private static readonly char[] lowerAlphaNumeric = "abcdefghijklmnopqrstuvwxyz0123456789".ToCharArray();
        private static readonly char[] specialChars = new char[] { '!', '=', '?' };

        private static int GetRandomInt(int max) {
            if (max <= 0) throw new ArgumentOutOfRangeException("max");
            uint uMax = (uint)max;
            uint limit = uint.MaxValue - (uint.MaxValue % uMax);
            byte[] bytes = new byte[4];
            uint val;
            do {
                rng.GetBytes(bytes);
                val = BitConverter.ToUInt32(bytes, 0);
            } while (val >= limit);
            return (int)(val % uMax);
        }

        public static string Generate(int baseLength) {
            if (baseLength < 11) baseLength = 11;
            if (baseLength > 30) baseLength = 30;

            StringBuilder sb = new StringBuilder(baseLength + 1);
            sb.Append(upperLetters[GetRandomInt(upperLetters.Length)]);
            for (int i = 1; i < baseLength; i++) {
                sb.Append(lowerAlphaNumeric[GetRandomInt(lowerAlphaNumeric.Length)]);
            }
            sb.Append(specialChars[GetRandomInt(specialChars.Length)]);
            return sb.ToString();
        }

        private static readonly Dictionary<char, string> natoDict = new Dictionary<char, string> {
            {'a', "Alpha"}, {'b', "Bravo"}, {'c', "Charlie"}, {'d', "Delta"}, {'e', "Echo"},
            {'f', "Foxtrot"}, {'g', "Golf"}, {'h', "Hotel"}, {'i', "India"}, {'j', "Juliett"},
            {'k', "Kilo"}, {'l', "Lima"}, {'m', "Mike"}, {'n', "November"}, {'o', "Oscar"},
            {'p', "Papa"}, {'q', "Quebec"}, {'r', "Romeo"}, {'s', "Sierra"}, {'t', "Tango"},
            {'u', "Uniform"}, {'v', "Victor"}, {'w', "Whiskey"}, {'x', "X-ray"}, {'y', "Yankee"},
            {'z', "Zulu"},
            {'0', "Zero (0)"}, {'1', "One (1)"}, {'2', "Two (2)"}, {'3', "Three (3)"}, {'4', "Four (4)"},
            {'5', "Five (5)"}, {'6', "Six (6)"}, {'7', "Seven (7)"}, {'8', "Eight (8)"}, {'9', "Nine (9)"},
            {'!', "Exclamation Point (!)"}, {'=', "Equals Sign (=)"}, {'?', "Question Mark (?)"}
        };

        public static string GetPhoneticBreakdown(string password, bool multiline) {
            if (string.IsNullOrEmpty(password)) return string.Empty;
            StringBuilder sb = new StringBuilder();

            for (int i = 0; i < password.Length; i++) {
                char c = password[i];
                if (i > 0) sb.Append(multiline ? Environment.NewLine : "  |  ");
                if (multiline) sb.Append((i + 1).ToString().PadLeft(2, ' ')).Append(".  ");

                if (char.IsUpper(c)) {
                    char lower = char.ToLowerInvariant(c);
                    string word = natoDict.ContainsKey(lower) ? natoDict[lower] : c.ToString();
                    sb.Append(c).Append("  -->  ").Append(word.ToUpperInvariant()).Append(" [UPPERCASE]");
                } else if (char.IsLower(c)) {
                    string word = natoDict.ContainsKey(c) ? natoDict[c] : c.ToString();
                    sb.Append(c).Append("  -->  ").Append(word.ToLowerInvariant());
                } else {
                    string word = natoDict.ContainsKey(c) ? natoDict[c] : c.ToString();
                    sb.Append(c).Append("  -->  ").Append(word);
                }
            }
            return sb.ToString();
        }
    }

    public static class FormDragger {
        public static void Attach(Form form, Control handle) {
            if (form == null || handle == null) return;
            handle.Cursor = Cursors.SizeAll;

            bool isDragging = false;
            Point startMouse = Point.Empty;
            Point startLocation = Point.Empty;

            handle.MouseDown += (s, e) => {
                if (e.Button == MouseButtons.Left) {
                    isDragging = true;
                    startMouse = Cursor.Position;
                    startLocation = form.Location;
                }
            };
            handle.MouseMove += (s, e) => {
                if (isDragging) {
                    Point currentCursor = Cursor.Position;
                    form.Location = new Point(
                        startLocation.X + (currentCursor.X - startMouse.X),
                        startLocation.Y + (currentCursor.Y - startMouse.Y)
                    );
                }
            };
            handle.MouseUp += (s, e) => {
                if (e.Button == MouseButtons.Left) isDragging = false;
            };
        }
    }

    public class HotkeyReceiver : Form {
        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool RegisterHotKey(IntPtr hWnd, int id, int fsModifiers, int vk);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool UnregisterHotKey(IntPtr hWnd, int id);

        public const int WM_HOTKEY = 0x0312;
        public const int VK_F8 = 0x77;

        public event EventHandler OnHotkeyPressed;

        public HotkeyReceiver() {
            this.ShowInTaskbar = false;
            this.WindowState = FormWindowState.Minimized;
            this.FormBorderStyle = FormBorderStyle.None;
            this.Size = new Size(0, 0);
        }

        protected override void WndProc(ref Message m) {
            if (m.Msg == WM_HOTKEY && m.WParam.ToInt32() == 100) {
                var handler = OnHotkeyPressed;
                if (handler != null) handler(this, EventArgs.Empty);
            }
            base.WndProc(ref m);
        }

        protected override void SetVisibleCore(bool value) {
            base.SetVisibleCore(false);
        }
    }

    // Click-through, non-activating, 50%-transparent top banner for active recording
    public class RecordingOverlay : Form {
        private const int WS_EX_TRANSPARENT = 0x00000020;
        private const int WS_EX_TOOLWINDOW  = 0x00000080;
        private const int WS_EX_NOACTIVATE  = 0x08000000;
        private Label lblText;

        public RecordingOverlay() {
            this.FormBorderStyle = FormBorderStyle.None;
            this.StartPosition = FormStartPosition.Manual;
            this.TopMost = true;
            this.ShowInTaskbar = false;
            this.Opacity = 0.55;
            this.BackColor = Color.FromArgb(185, 28, 28);
            this.Size = new Size(360, 30);

            lblText = new Label();
            lblText.Dock = DockStyle.Fill;
            lblText.TextAlign = ContentAlignment.MiddleCenter;
            lblText.ForeColor = Color.White;
            lblText.Font = new Font("Segoe UI", 9, FontStyle.Bold);
            this.Controls.Add(lblText);
        }

        protected override CreateParams CreateParams {
            get {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE;
                return cp;
            }
        }

        protected override bool ShowWithoutActivation {
            get { return true; }
        }

        public void ShowBannerUnused(int slot) {
            this.Opacity = 0.55;
            this.BackColor = Color.FromArgb(185, 28, 28);
            lblText.ForeColor = Color.White;
            this.Size = new Size(360, 30);
            lblText.Text = string.Format("\u25CF REC R{0}   |   F8 to save   |   Esc to cancel", slot);
            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            this.Location = new Point(wa.Left + (wa.Width - this.Width) / 2, wa.Top + 8);
            this.Visible = true;
        }

        public void ShowToast(string message, Color bg, Color fg) {
            this.Opacity = 0.88;
            this.BackColor = bg;
            lblText.ForeColor = fg;
            this.Size = new Size(310, 32);
            lblText.Text = message;
            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            this.Location = new Point(wa.Right - this.Width - 14, wa.Bottom - this.Height - 14);
            this.Visible = true;
        }
    }


    public sealed class BookmarkEntry {
        public string Name { get; set; }
        public string Url { get; set; }
        public string Folder { get; set; }
    }

    public static class BookmarkCodec {
        private static readonly Regex TagRegex = new Regex(
            @"<H3[^>]*>(?<folder>.*?)</H3>|</DL>|<A\s+[^>]*HREF\s*=\s*[""'](?<url>[^""']+)[""'][^>]*>(?<title>.*?)</A>",
            RegexOptions.Compiled | RegexOptions.IgnoreCase | RegexOptions.Singleline
        );
        private static readonly Regex StripTagsRegex = new Regex(@"<[^>]+>", RegexOptions.Compiled);

        public static List<BookmarkEntry> ParseNetscapeHtml(string html) {
            var results = new List<BookmarkEntry>();
            if (string.IsNullOrEmpty(html)) return results;

            var folderStack = new Stack<string>();
            bool pendingFolder = false;

            MatchCollection matches = TagRegex.Matches(html);
            foreach (Match m in matches) {
                string val = m.Value;
                if (val.StartsWith("<H3", StringComparison.OrdinalIgnoreCase)) {
                    string rawFolder = StripTagsRegex.Replace(m.Groups["folder"].Value, string.Empty);
                    string cleanFolder = WebUtility.HtmlDecode(rawFolder).Trim();
                    if (cleanFolder.Length > 0) {
                        folderStack.Push(cleanFolder);
                        pendingFolder = true;
                    }
                } else if (val.StartsWith("</DL", StringComparison.OrdinalIgnoreCase)) {
                    if (folderStack.Count > 0) {
                        folderStack.Pop();
                    }
                    pendingFolder = false;
                } else if (m.Groups["url"].Success) {
                    pendingFolder = false;
                    string url = WebUtility.HtmlDecode(m.Groups["url"].Value).Trim();
                    Uri uri;
                    if (!Uri.TryCreate(url, UriKind.Absolute, out uri)) continue;
                    if (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps) continue;

                    string rawTitle = StripTagsRegex.Replace(m.Groups["title"].Value, string.Empty);
                    string title = WebUtility.HtmlDecode(rawTitle).Trim();
                    if (title.Length == 0) title = uri.Host;

                    string[] arr = folderStack.ToArray();
                    Array.Reverse(arr);
                    string folderPath = string.Join("/", arr);

                    results.Add(new BookmarkEntry {
                        Name = title.Replace(",", " ").Trim(),
                        Url = url,
                        Folder = folderPath
                    });
                }
            }
            if (pendingFolder) folderStack.Clear();
            return results;
        }

        private class FolderNode {
            public string Name;
            public Dictionary<string, FolderNode> SubFolders = new Dictionary<string, FolderNode>(StringComparer.OrdinalIgnoreCase);
            public List<BookmarkEntry> Links = new List<BookmarkEntry>();
        }

        public static string BuildNetscapeHtml(BookmarkEntry[] entries) {
            var root = new FolderNode { Name = string.Empty };
            if (entries != null) {
                foreach (BookmarkEntry e in entries) {
                    if (e == null || string.IsNullOrEmpty(e.Url)) continue;
                    FolderNode cur = root;
                    if (!string.IsNullOrEmpty(e.Folder)) {
                        string[] parts = e.Folder.Split(new char[] { '/', '\\' }, StringSplitOptions.RemoveEmptyEntries);
                        foreach (string p in parts) {
                            string seg = p.Trim();
                            if (seg.Length == 0) continue;
                            FolderNode next;
                            if (!cur.SubFolders.TryGetValue(seg, out next)) {
                                next = new FolderNode { Name = seg };
                                cur.SubFolders[seg] = next;
                            }
                            cur = next;
                        }
                    }
                    cur.Links.Add(e);
                }
            }

            var sb = new StringBuilder();
            sb.AppendLine("<!DOCTYPE NETSCAPE-Bookmark-file-1>");
            sb.AppendLine("<!-- This is an automatically generated file. -->");
            sb.AppendLine("<META HTTP-EQUIV=\"Content-Type\" CONTENT=\"text/html; charset=UTF-8\">");
            sb.AppendLine("<TITLE>Bookmarks</TITLE>");
            sb.AppendLine("<H1>Bookmarks</H1>");
            sb.AppendLine("<DL><p>");
            WriteFolderNode(sb, root, 1);
            sb.AppendLine("</DL><p>");
            return sb.ToString();
        }

        private static void WriteFolderNode(StringBuilder sb, FolderNode node, int indent) {
            string pad = new string(' ', indent * 4);
            foreach (var kv in node.SubFolders) {
                sb.Append(pad).Append("<DT><H3>").Append(WebUtility.HtmlEncode(kv.Value.Name)).AppendLine("</H3>");
                sb.Append(pad).AppendLine("<DL><p>");
                WriteFolderNode(sb, kv.Value, indent + 1);
                sb.Append(pad).AppendLine("</DL><p>");
            }
            foreach (var link in node.Links) {
                string name = string.IsNullOrEmpty(link.Name) ? link.Url : link.Name;
                sb.Append(pad).Append("<DT><A HREF=\"").Append(WebUtility.HtmlEncode(link.Url)).Append("\">")
                  .Append(WebUtility.HtmlEncode(name)).AppendLine("</A>");
            }
        }
    }

    public sealed class SevenSegmentDisplay : Control {
        private string _displayText = "05:00";
        private Color _segmentColor = Color.FromArgb(52, 211, 153);
        private Color _dimColor = Color.FromArgb(30, 52, 211, 153);

        public string DisplayText {
            get { return _displayText; }
            set {
                string next = value ?? "00:00";
                if (_displayText != next) {
                    _displayText = next;
                    Invalidate();
                }
            }
        }

        public Color SegmentColor {
            get { return _segmentColor; }
            set {
                _segmentColor = value;
                _dimColor = Color.FromArgb(32, value.R, value.G, value.B);
                Invalidate();
            }
        }

        public SevenSegmentDisplay() {
            this.DoubleBuffered = true;
            this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            this.Cursor = Cursors.Hand;
            this.BackColor = Color.FromArgb(15, 23, 42);
        }

        private static readonly int[] DigitMasks = new int[] {
            0x3F, // 0: a b c d e f
            0x06, // 1: b c
            0x5B, // 2: a b d e g
            0x4F, // 3: a b c d g
            0x66, // 4: b c f g
            0x6D, // 5: a c d f g
            0x7D, // 6: a c d e f g
            0x07, // 7: a b c
            0x7F, // 8: a b c d e f g
            0x6F  // 9: a b c d f g
        };

        protected override void OnPaint(PaintEventArgs e) {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.Clear(this.BackColor);

            string txt = _displayText;
            if (string.IsNullOrEmpty(txt)) return;

            int padX = Math.Max(10, (int)(this.Width * 0.06f));
            int padY = Math.Max(8, (int)(this.Height * 0.14f));
            float availW = this.Width - (padX * 2);
            float availH = this.Height - (padY * 2);
            if (availW <= 10 || availH <= 10) return;

            // Count slots: digits=1.0, colon=0.42, gap=0.22
            float totalUnits = 0f;
            for (int i = 0; i < txt.Length; i++) {
                if (i > 0) totalUnits += 0.22f;
                totalUnits += (txt[i] == ':') ? 0.36f : 1.0f;
            }

            float digitW = Math.Min(availW / totalUnits, availH * 0.56f);
            float digitH = digitW / 0.56f;
            if (digitH > availH) {
                digitH = availH;
                digitW = digitH * 0.56f;
            }

            float usedW = digitW * totalUnits;
            float x = (this.Width - usedW) * 0.5f;
            float y = (this.Height - digitH) * 0.5f;
            float t = Math.Max(2.5f, digitW * 0.17f);

            using (var litBrush = new SolidBrush(_segmentColor))
            using (var dimBrush = new SolidBrush(_dimColor)) {
                for (int i = 0; i < txt.Length; i++) {
                    if (i > 0) x += digitW * 0.22f;
                    char c = txt[i];
                    if (c == ':') {
                        float cw = digitW * 0.36f;
                        float dotR = Math.Max(2.2f, t * 0.52f);
                        float cx = x + (cw - dotR * 2f) * 0.5f;
                        g.FillEllipse(litBrush, cx, y + digitH * 0.30f - dotR, dotR * 2f, dotR * 2f);
                        g.FillEllipse(litBrush, cx, y + digitH * 0.70f - dotR, dotR * 2f, dotR * 2f);
                        x += cw;
                    } else {
                        int mask = (c >= '0' && c <= '9') ? DigitMasks[c - '0'] : (c == '-' ? 0x40 : 0);
                        DrawDigit(g, x, y, digitW, digitH, t, mask, litBrush, dimBrush);
                        x += digitW;
                    }
                }
            }
        }

        private static void DrawDigit(Graphics g, float x, float y, float w, float h, float t, int mask, Brush lit, Brush dim) {
            float halfH = h * 0.5f;
            float gap = Math.Max(1.0f, t * 0.14f);
            float ht = t * 0.5f;

            // a (top horizontal)
            FillHSeg(g, (mask & 0x01) != 0 ? lit : dim, x + ht + gap, y, w - t - gap * 2, t);
            // d (bottom horizontal)
            FillHSeg(g, (mask & 0x08) != 0 ? lit : dim, x + ht + gap, y + h - t, w - t - gap * 2, t);
            // g (middle horizontal)
            FillHSeg(g, (mask & 0x40) != 0 ? lit : dim, x + ht + gap, y + halfH - ht, w - t - gap * 2, t);

            // f (top-left vertical)
            FillVSeg(g, (mask & 0x20) != 0 ? lit : dim, x, y + ht + gap, t, halfH - t - gap * 2);
            // b (top-right vertical)
            FillVSeg(g, (mask & 0x02) != 0 ? lit : dim, x + w - t, y + ht + gap, t, halfH - t - gap * 2);
            // e (bottom-left vertical)
            FillVSeg(g, (mask & 0x10) != 0 ? lit : dim, x, y + halfH + ht + gap, t, halfH - t - gap * 2);
            // c (bottom-right vertical)
            FillVSeg(g, (mask & 0x04) != 0 ? lit : dim, x + w - t, y + halfH + ht + gap, t, halfH - t - gap * 2);
        }

        private static void FillHSeg(Graphics g, Brush b, float x, float y, float len, float t) {
            if (len <= t) return;
            float ht = t * 0.5f;
            PointF[] pts = new PointF[] {
                new PointF(x, y + ht),
                new PointF(x + ht, y),
                new PointF(x + len - ht, y),
                new PointF(x + len, y + ht),
                new PointF(x + len - ht, y + t),
                new PointF(x + ht, y + t)
            };
            g.FillPolygon(b, pts);
        }

        private static void FillVSeg(Graphics g, Brush b, float x, float y, float t, float len) {
            if (len <= t) return;
            float ht = t * 0.5f;
            PointF[] pts = new PointF[] {
                new PointF(x + ht, y),
                new PointF(x + t, y + ht),
                new PointF(x + t, y + len - ht),
                new PointF(x + ht, y + len),
                new PointF(x, y + len - ht),
                new PointF(x, y + ht)
            };
            g.FillPolygon(b, pts);
        }
    }

    public sealed class RangePingResult {
        public string Ip { get; set; }
        public int LastOctet { get; set; }
        public bool IsOnline { get; set; }
        public string Status { get; set; }
        public long LatencyMs { get; set; }
        public string Hostname { get; set; }
    }

    public sealed class RangeScanner {
        private CancellationTokenSource _cts;
        private RangePingResult[] _results = new RangePingResult[0];
        private volatile bool _isRunning = false;
        private int _completed = 0;
        private int _total = 0;

        public bool IsRunning { get { return _isRunning; } }
        public int CompletedCount { get { return Volatile.Read(ref _completed); } }
        public int TotalCount { get { return Volatile.Read(ref _total); } }

        public void StartScan(int o1, int o2, int o3, int startOctet, int endOctet) {
            Cancel();
            if (o1 < 0 || o1 > 255 || o2 < 0 || o2 > 255 || o3 < 0 || o3 > 255)
                throw new ArgumentOutOfRangeException("Network octets must be 0..255.");
            if (startOctet < 0 || startOctet > 255 || endOctet < 0 || endOctet > 255 || startOctet > endOctet)
                throw new ArgumentOutOfRangeException("End octet must be >= Start octet (0..255).");

            int count = (endOctet - startOctet) + 1;
            _results = new RangePingResult[count];
            Volatile.Write(ref _completed, 0);
            Volatile.Write(ref _total, count);
            _cts = new CancellationTokenSource();
            CancellationToken token = _cts.Token;
            _isRunning = true;

            Task.Run(async () => {
                using (var sem = new SemaphoreSlim(16, 16)) {
                    var tasks = new List<Task>(count);
                    for (int idx = 0; idx < count; idx++) {
                        int localIdx = idx;
                        int octet = startOctet + idx;
                        string ip = string.Format("{0}.{1}.{2}.{3}", o1, o2, o3, octet);
                        tasks.Add(Task.Run(async () => {
                            bool acquired = false;
                            try {
                                await sem.WaitAsync(token).ConfigureAwait(false);
                                acquired = true;
                                token.ThrowIfCancellationRequested();

                                bool online = false;
                                long latency = -1;
                                string statusText = "Timeout";

                                using (var pinger = new Ping()) {
                                    for (int attempt = 0; attempt < 2; attempt++) {
                                        if (token.IsCancellationRequested) break;
                                        try {
                                            PingReply reply = await pinger.SendPingAsync(ip, 900).ConfigureAwait(false);
                                            if (reply.Status == IPStatus.Success) {
                                                online = true;
                                                latency = reply.RoundtripTime;
                                                statusText = "Online";
                                                break;
                                            }
                                            statusText = reply.Status.ToString();
                                        } catch {
                                            statusText = "Error";
                                        }
                                    }
                                }

                                string host = "N/A";
                                if (online && !token.IsCancellationRequested) {
                                    try {
                                        Task<IPHostEntry> dnsTask = Dns.GetHostEntryAsync(ip);
                                        Task finished = await Task.WhenAny(dnsTask, Task.Delay(600, token)).ConfigureAwait(false);
                                        if (finished == dnsTask && dnsTask.Status == TaskStatus.RanToCompletion && dnsTask.Result != null) {
                                            if (!string.IsNullOrEmpty(dnsTask.Result.HostName)) {
                                                host = dnsTask.Result.HostName;
                                            }
                                        }
                                    } catch {
                                        host = "N/A";
                                    }
                                }

                                _results[localIdx] = new RangePingResult {
                                    Ip = ip,
                                    LastOctet = octet,
                                    IsOnline = online,
                                    Status = online ? "Online" : "Timeout",
                                    LatencyMs = latency,
                                    Hostname = host
                                };
                            } catch (OperationCanceledException) {
                            } finally {
                                if (acquired) sem.Release();
                                Interlocked.Increment(ref _completed);
                            }
                        }, token));
                    }

                    try {
                        await Task.WhenAll(tasks).ConfigureAwait(false);
                    } catch {
                    } finally {
                        _isRunning = false;
                    }
                }
            });
        }

        public void Cancel() {
            var cts = _cts;
            if (cts != null) {
                try { cts.Cancel(); } catch { }
                try { cts.Dispose(); } catch { }
                _cts = null;
            }
            _isRunning = false;
        }

        public RangePingResult[] GetSnapshot() {
            RangePingResult[] src = _results;
            if (src == null) return new RangePingResult[0];
            var list = new List<RangePingResult>(src.Length);
            for (int i = 0; i < src.Length; i++) {
                if (src[i] != null) list.Add(src[i]);
            }
            return list.ToArray();
        }
    }

    public sealed class OutagePinger {
        private CancellationTokenSource _cts;
        private readonly ConcurrentQueue<string> _liveQueue = new ConcurrentQueue<string>();
        private readonly List<string>[] _perTargetLines = new List<string>[3];
        private volatile bool _isRunning = false;
        private int _targetCount = 0;

        public bool IsRunning { get { return _isRunning; } }

        public void Start(string[] headers, string[] targets) {
            Cancel();
            string tmp;
            while (_liveQueue.TryDequeue(out tmp)) { }

            if (targets == null || targets.Length == 0) {
                _isRunning = false;
                return;
            }

            _targetCount = Math.Min(targets.Length, 3);
            for (int i = 0; i < _targetCount; i++) {
                _perTargetLines[i] = new List<string>();
                _perTargetLines[i].Add(headers[i]);
            }

            _cts = new CancellationTokenSource();
            CancellationToken token = _cts.Token;
            _isRunning = true;
            _liveQueue.Enqueue("Running parallel ICMP probes (4 packets per target)...");

            Task.Run(async () => {
                try {
                    var tasks = new List<Task>(_targetCount);
                    for (int idx = 0; idx < _targetCount; idx++) {
                        int i = idx;
                        string target = targets[i];
                        string hdr = headers[i];
                        tasks.Add(Task.Run(async () => {
                            int sent = 0, received = 0;
                            var buf = new byte[32];
                            using (var pinger = new Ping()) {
                                for (int p = 0; p < 4; p++) {
                                    if (token.IsCancellationRequested) break;
                                    sent++;
                                    string line;
                                    try {
                                        PingReply reply = await pinger.SendPingAsync(target, 1500, buf).ConfigureAwait(false);
                                        if (reply.Status == IPStatus.Success) {
                                            received++;
                                            int ttl = (reply.Options != null) ? reply.Options.Ttl : 0;
                                            line = string.Format("Reply from {0}: bytes=32 time={1}ms TTL={2}", reply.Address, reply.RoundtripTime, ttl);
                                        } else if (reply.Status == IPStatus.TimedOut) {
                                            line = "Request timed out.";
                                        } else {
                                            line = string.Format("Ping status: {0}", reply.Status);
                                        }
                                    } catch (Exception ex) {
                                        line = string.Format("Ping error: {0}", ex.Message);
                                    }
                                    _perTargetLines[i].Add(line);
                                    _liveQueue.Enqueue(string.Format("[{0}] {1}", target, line));
                                    if (p < 3 && !token.IsCancellationRequested) {
                                        try { await Task.Delay(300, token).ConfigureAwait(false); } catch { break; }
                                    }
                                }
                            }
                            int lost = sent - received;
                            int pct = (sent > 0) ? (int)Math.Round((lost * 100.0) / sent) : 0;
                            string summary = string.Format("Packets: Sent = {0}, Received = {1}, Lost = {2} ({3}% loss)", sent, received, lost, pct);
                            _perTargetLines[i].Add(summary);
                        }, token));
                    }
                    await Task.WhenAll(tasks).ConfigureAwait(false);
                } catch {
                } finally {
                    _isRunning = false;
                }
            });
        }

        public string[] DrainLiveLines() {
            var list = new List<string>();
            string item;
            while (_liveQueue.TryDequeue(out item)) {
                list.Add(item);
            }
            return list.ToArray();
        }

        public string[] GetOrderedReport() {
            var all = new List<string>();
            for (int i = 0; i < _targetCount; i++) {
                if (_perTargetLines[i] != null) {
                    all.Add(string.Empty);
                    all.AddRange(_perTargetLines[i]);
                }
            }
            return all.ToArray();
        }

        public void Cancel() {
            var cts = _cts;
            if (cts != null) {
                try { cts.Cancel(); } catch { }
                try { cts.Dispose(); } catch { }
                _cts = null;
            }
            _isRunning = false;
        }
    }
}
"@
    try {
        Add-Type -TypeDefinition $csharpCode -ReferencedAssemblies "System.Windows.Forms", "System.Drawing" -ErrorAction Stop
    } catch {
        Write-CompanionLog -Level "ERROR" -Message ("Add-Type C# compilation failed: " + $_.Exception.Message)
        throw
    }
}
