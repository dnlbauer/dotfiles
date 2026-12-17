# PowerShell profile for Windows. Loaded by a line in $PROFILE, for scripts too, so
# keep it silent. Must work in Windows PowerShell 5.1 and in 7. Keep it ASCII: 5.1
# reads files without a BOM in the system's legacy code page.

# Accept both `resume` and `--resume` for every AI tool: runs the real program
# behind a wrapper function, with a leading $From argument replaced by $To.
function Invoke-WithResume($Invocation, $Arguments, $From, $To, $Piped) {
    $name = $Invocation.MyCommand.Name
    $program = Get-Command $name -CommandType Application, ExternalScript -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $program) { Write-Error "${name}: command not found"; return }

    $list = [System.Collections.ArrayList]@($Arguments)

    # PowerShell drops `--` when calling a function; put it back where it was.
    $typed = $Invocation.Line.Substring($Invocation.OffsetInLine - 1)
    $errors = $null
    $position = -1
    foreach ($token in [System.Management.Automation.PSParser]::Tokenize($typed, [ref]$errors)) {
        if ($token.Content -eq '--' -and $token.Type -ne 'String') {
            if ($position -le $list.Count) { $list.Insert($position, '--') }
            break
        }
        if ($token.Type -in 'Operator', 'StatementSeparator', 'NewLine') { break }
        $position++
    }

    if ($list.Count -and $list[0] -ceq $From) { $list[0] = $To }
    if ($Invocation.ExpectingInput) { $Piped | & $program @list } else { & $program @list }
}
function claude { Invoke-WithResume $MyInvocation $args 'resume' '--resume' $input }
function codex { Invoke-WithResume $MyInvocation $args '--resume' 'resume' $input }
function copilot { Invoke-WithResume $MyInvocation $args 'resume' '--resume' $input }
