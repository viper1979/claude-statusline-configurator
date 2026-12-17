<#
.SYNOPSIS
    Tests for the config export of statusline-configurator.html.
.DESCRIPTION
    The block between `// @export-begin` and `// @export-end` is cut out of the HTML
    and evaluated in Node without a DOM, like the conformance block. Each test passes
    one field object to serializeFieldForExport and checks the exported JSON.
#>
BeforeAll {
    $script:HtmlPath = Join-Path $PSScriptRoot '../statusline-configurator.html'

    # Node is required: a skipped export check would hide regressions.
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
        throw "node not found on PATH, required by tests/export.Tests.ps1"
    }

    # Node script: extracts the export block, evaluates it DOM-free and serializes the field.
    $script:NodeScript = @'
const fs = require('fs'), vm = require('vm');
// With node -e the first user argument is argv[1].
const [htmlPath, fieldPath] = process.argv.slice(1);
// PowerShell may write a BOM; JSON.parse rejects it.
const field = JSON.parse(fs.readFileSync(fieldPath, 'utf8').replace(/^\uFEFF/, ''));
const html  = fs.readFileSync(htmlPath, 'utf8');
const begin = '// @export-begin', end = '// @export-end';
const start = html.indexOf(begin), stop = html.indexOf(end);
if (start < 0 || stop < start) { process.stderr.write('export markers not found'); process.exit(1); }
const context = vm.createContext({});
vm.runInContext(html.slice(start + begin.length, stop), context);
const serialize = vm.runInContext('serializeFieldForExport', context);
process.stdout.write(JSON.stringify(serialize(field)));
'@

    <#
    .SYNOPSIS
        Serializes one field through the configurator's export function.
    .PARAMETER Field
        Hashtable with the field as the configurator holds it in its state.
    .OUTPUTS
        PSCustomObject parsed from the exported field JSON.
    #>
    function Invoke-SerializeField {
        param([hashtable]$Field)
        # The field goes through a temp file: native argument passing mangles JSON quotes on Windows.
        $fieldFile = New-TemporaryFile
        try {
            $Field | ConvertTo-Json -Depth 5 -Compress | Set-Content -Path $fieldFile -Encoding UTF8
            $output = & node -e $script:NodeScript $script:HtmlPath $fieldFile.FullName 2>&1
            if ($LASTEXITCODE -ne 0) { throw "node failed: $output" }
            return ($output -join "`n") | ConvertFrom-Json
        } finally {
            Remove-Item $fieldFile -ErrorAction SilentlyContinue
        }
    }
}

Describe 'serializeFieldForExport' {
    It 'drops dataType, format and formatOptions of a progressbar' {
        # Arrange: stale values left by an older configurator version
        $field = @{
            type = 'progressbar'; key = 'context_window.used_percentage'; text = ''
            progressStyle = 'color-coded'; barBrackets = $false; barCharset = 'braille'
            dataType = 'unix_timestamp'; format = 'hours'; formatOptions = @{ customPattern = 'HH' }
        }

        # Act
        $exported = Invoke-SerializeField -Field $field

        # Assert
        $exported.PSObject.Properties.Name | Should -Not -Contain 'dataType'
        $exported.PSObject.Properties.Name | Should -Not -Contain 'format'
        $exported.PSObject.Properties.Name | Should -Not -Contain 'formatOptions'
        $exported.barCharset | Should -Be 'braille'
        $exported.barBrackets | Should -BeFalse
    }

    It 'keeps dataType, format and formatOptions of a plain field' {
        # Arrange
        $field = @{
            type = 'field'; key = 'rate_limits.five_hour.resets_at'
            dataType = 'unix_timestamp'; format = 'custom'; formatOptions = @{ customPattern = 'HH:mm' }
        }

        # Act
        $exported = Invoke-SerializeField -Field $field

        # Assert
        $exported.dataType | Should -Be 'unix_timestamp'
        $exported.format | Should -Be 'custom'
        $exported.formatOptions.customPattern | Should -Be 'HH:mm'
    }

    It 'keeps the format of a <Type> field' -ForEach @(
        @{ Type = 'effort' }, @{ Type = 'thinking_enabled' }
    ) {
        # Arrange: these types store their display variant in format
        $field = @{ type = $Type; format = 'custom' }

        # Act
        $exported = Invoke-SerializeField -Field $field

        # Assert
        $exported.format | Should -Be 'custom'
    }
}
