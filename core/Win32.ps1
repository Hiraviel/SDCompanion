# ==============================================================================
# Module: core/Win32.ps1
# Purpose: In-memory C# P/Invoke definitions, Native Dragging & CSPRNG Password Engine
# ==============================================================================

if (-not ([System.Management.Automation.PSTypeName]'SDTool.NativeMethods').Type) {
    $csharpCode = @"
using System;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Collections.Generic;
using System.Windows.Forms;

namespace SDTool {
    public static class NativeMethods {
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern bool SetProcessWorkingSetSize(IntPtr hProcess, int dwMinimumWorkingSetSize, int dwMaximumWorkingSetSize);
    }

    public static class PasswordGenerator {
        private static readonly RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider();
        private static readonly char[] upperLetters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".ToCharArray();
        private static readonly char[] lowerAlphaNumeric = "abcdefghijklmnopqrstuvwxyz0123456789".ToCharArray();
        private static readonly char[] specialChars = new char[] { '!', '=', '?' };

        private static int GetRandomInt(int max) {
            byte[] bytes = new byte[4];
            rng.GetBytes(bytes);
            uint val = BitConverter.ToUInt32(bytes, 0);
            return (int)(val % (uint)max);
        }

        public static string Generate(int baseLength) {
            if (baseLength < 11) baseLength = 11;
            if (baseLength > 30) baseLength = 30;

            StringBuilder sb = new StringBuilder(baseLength + 1);

            // 1. First character: Uppercase Letter
            sb.Append(upperLetters[GetRandomInt(upperLetters.Length)]);

            // 2. Middle characters (baseLength - 1): random lowercase letters and numbers
            for (int i = 1; i < baseLength; i++) {
                sb.Append(lowerAlphaNumeric[GetRandomInt(lowerAlphaNumeric.Length)]);
            }

            // 3. Terminal special character (+1): '!', '=', or '?'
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
                if (i > 0) {
                    if (multiline) {
                        sb.AppendLine();
                    } else {
                        sb.Append("  |  ");
                    }
                }

                if (multiline) {
                    string idx = (i + 1).ToString().PadLeft(2, ' ') + ".  ";
                    sb.Append(idx);
                }

                if (char.IsUpper(c)) {
                    char lower = char.ToLower(c);
                    string word = natoDict.ContainsKey(lower) ? natoDict[lower] : c.ToString();
                    sb.Append(c).Append("  -->  ").Append(word.ToUpper()).Append(" [UPPERCASE]");
                } else if (char.IsDigit(c)) {
                    string word = natoDict.ContainsKey(c) ? natoDict[c] : c.ToString();
                    sb.Append(c).Append("  -->  ").Append(word);
                } else if (char.IsLower(c)) {
                    string word = natoDict.ContainsKey(c) ? natoDict[c] : c.ToString();
                    sb.Append(c).Append("  -->  ").Append(word.ToLower());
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
                if (e.Button == MouseButtons.Left) {
                    isDragging = false;
                }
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
                if (OnHotkeyPressed != null) {
                    OnHotkeyPressed(this, EventArgs.Empty);
                }
            }
            base.WndProc(ref m);
        }

        protected override void SetVisibleCore(bool value) {
            base.SetVisibleCore(false);
        }
    }
}
"@
    Add-Type -TypeDefinition $csharpCode -ReferencedAssemblies "System.Windows.Forms", "System.Drawing"
}
