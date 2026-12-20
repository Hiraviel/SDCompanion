# ==============================================================================
# Module: core/Memory.ps1
# Purpose: Active memory management, Garbage Collection & Working Set trimming
# ==============================================================================

function Trim-ProcessMemory {
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    [System.GC]::Collect()
    try {
        $proc = [System.Diagnostics.Process]::GetCurrentProcess()
        $minusOne = [System.IntPtr]::new(-1)
        [void][SDTool.NativeMethods]::SetProcessWorkingSetSize($proc.Handle, $minusOne, $minusOne)
    } catch {
        Write-CompanionLog -Level "WARN" -Message "Trim-ProcessMemory failed: $($_.Exception.Message)"
    }
}
