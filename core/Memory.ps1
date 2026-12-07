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
        [SDTool.NativeMethods]::SetProcessWorkingSetSize($proc.Handle, -1, -1)
    } catch {}
}
