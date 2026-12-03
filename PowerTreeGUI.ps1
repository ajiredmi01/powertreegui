#requires -Version 5.1
# PowerTree GUI - pohon folder/file dengan pengaturan kedalaman, pengecualian, preview, dan export.
# Berjalan di Windows PowerShell 5.1 maupun PowerShell 7. Dapat dikonversi ke .exe dengan ps2exe.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------------------------------------------------------------- logika tree

function Split-Patterns([string]$text) {
    @($text -split '[,;]' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Test-AnyMatch([string]$name, [string[]]$patterns) {
    foreach ($p in $patterns) { if ($name -like $p) { return $true } }
    return $false
}

function Build-Tree {
    param(
        [string]$Path,
        [int]$Depth,
        [string[]]$ExcludeDir,
        [string[]]$ExcludeFile,
        [bool]$IncludeFiles,
        [bool]$ShowHidden,
        [string]$SkipFull,
        $Lines,
        [string]$Indent = ''
    )

    try {
        if ($ShowHidden) { $children = @(Get-ChildItem -LiteralPath $Path -Force -ErrorAction Stop) }
        else             { $children = @(Get-ChildItem -LiteralPath $Path -ErrorAction Stop) }
    } catch {
        $Lines.Add("$Indent[akses ditolak]")
        return
    }

    $items = @(
        $children | Where-Object {
            if ($_.PSIsContainer) {
                -not (Test-AnyMatch $_.Name $ExcludeDir)
            } else {
                $IncludeFiles -and
                -not (Test-AnyMatch $_.Name $ExcludeFile) -and
                ($_.FullName -ne $SkipFull)
            }
        } | Sort-Object @{ Expression = { -not $_.PSIsContainer } }, Name
    )

    for ($i = 0; $i -lt $items.Count; $i++) {
        $item   = $items[$i]
        $isLast = ($i -eq $items.Count - 1)
        $branch = if ($isLast) { '\--- ' } else { '+--- ' }
        $Lines.Add("$Indent$branch$($item.Name)")

        $isLink = [bool]($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
        if ($item.PSIsContainer -and $Depth -gt 1 -and -not $isLink) {
            $next = if ($isLast) { '     ' } else { '|    ' }
            Build-Tree -Path $item.FullName -Depth ($Depth - 1) `
                -ExcludeDir $ExcludeDir -ExcludeFile $ExcludeFile `
                -IncludeFiles $IncludeFiles -ShowHidden $ShowHidden `
                -SkipFull $SkipFull -Lines $Lines -Indent "$Indent$next"
        }
    }
}

# ---------------------------------------------------------------- UI

$form = New-Object System.Windows.Forms.Form
$form.Text = 'PowerTree GUI'
$form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object System.Drawing.Size(900, 660)
$form.MinimumSize = New-Object System.Drawing.Size(720, 520)
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

function Add-Control($type, $x, $y, $w, $h, $text, $anchor) {
    $c = New-Object $type
    $c.Location = New-Object System.Drawing.Point($x, $y)
    $c.Size = New-Object System.Drawing.Size($w, $h)
    if ($text)   { $c.Text = $text }
    if ($anchor) { $c.Anchor = $anchor }
    $form.Controls.Add($c)
    return $c
}

$TL  = 'Top, Left'
$TLR = 'Top, Left, Right'
$TR  = 'Top, Right'
$BL  = 'Bottom, Left'
$BLR = 'Bottom, Left, Right'
$BR  = 'Bottom, Right'

# Baris 1: folder
[void](Add-Control System.Windows.Forms.Label 15 19 120 23 'Folder:' $TL)
$txtPath   = Add-Control System.Windows.Forms.TextBox 140 15 620 25 '' $TLR
$btnBrowse = Add-Control System.Windows.Forms.Button  770 13 115 28 'Pilih Folder...' $TR

# Baris 2: kedalaman + opsi
[void](Add-Control System.Windows.Forms.Label 15 54 120 23 'Kedalaman:' $TL)
$numDepth = Add-Control System.Windows.Forms.NumericUpDown 140 50 70 25 '' $TL
$numDepth.Minimum = 1
$numDepth.Maximum = 99
$numDepth.Value   = 5
$chkFiles  = Add-Control System.Windows.Forms.CheckBox 240 52 130 24 'Sertakan file' $TL
$chkFiles.Checked = $true
$chkHidden = Add-Control System.Windows.Forms.CheckBox 380 52 220 24 'Tampilkan item tersembunyi' $TL
$chkHidden.Checked = $true

# Baris 3-4: pengecualian
[void](Add-Control System.Windows.Forms.Label 15 89 120 23 'Kecualikan folder:' $TL)
$txtExDir = Add-Control System.Windows.Forms.TextBox 140 85 620 25 'Lib,.git' $TLR
[void](Add-Control System.Windows.Forms.Label 770 89 120 23 'pisah dengan koma' $TR)

[void](Add-Control System.Windows.Forms.Label 15 124 120 23 'Kecualikan file:' $TL)
$txtExFile = Add-Control System.Windows.Forms.TextBox 140 120 620 25 '*.bak*' $TLR
[void](Add-Control System.Windows.Forms.Label 770 124 120 23 'wildcard: * dan ?' $TR)

# Baris 5: tombol preview + status
$btnPreview = Add-Control System.Windows.Forms.Button 140 155 160 30 'Perbarui Preview' $TL
$lblStatus  = Add-Control System.Windows.Forms.Label  315 162 570 23 'Pilih folder untuk memulai.' $TLR

# Preview
[void](Add-Control System.Windows.Forms.Label 15 195 120 20 'Preview:' $TL)
$txtPreview = Add-Control System.Windows.Forms.TextBox 15 218 870 342 '' 'Top, Bottom, Left, Right'
$txtPreview.Multiline  = $true
$txtPreview.ReadOnly   = $true
$txtPreview.ScrollBars = 'Both'
$txtPreview.WordWrap   = $false
$txtPreview.BackColor  = [System.Drawing.Color]::White
$txtPreview.Font       = New-Object System.Drawing.Font('Consolas', 9.5)

# Output
[void](Add-Control System.Windows.Forms.Label 15 577 120 23 'File output:' $BL)
$txtOut = Add-Control System.Windows.Forms.TextBox 140 573 620 25 '' $BLR
$txtOut.Text = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'tree_output.txt'
$btnOutBrowse = Add-Control System.Windows.Forms.Button 770 571 115 28 'Pilih Lokasi...' $BR

$btnSave = Add-Control System.Windows.Forms.Button 140 612 210 32 'Simpan ke file (timpa)' $BL
$btnCopy = Add-Control System.Windows.Forms.Button 360 612 150 32 'Salin ke clipboard' $BL
$btnOpen = Add-Control System.Windows.Forms.Button 520 612 120 32 'Buka file' $BL

# Pengaturan terakhir disimpan di registry (HKCU) agar terpulihkan saat dibuka lagi
$regPath = 'Software\PowerTreeGUI'

function Save-Settings {
    try {
        $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($regPath)
        $k.SetValue('Path',         $txtPath.Text,           'String')
        $k.SetValue('Depth',        [int]$numDepth.Value,    'DWord')
        $k.SetValue('IncludeFiles', [int]$chkFiles.Checked,  'DWord')
        $k.SetValue('ShowHidden',   [int]$chkHidden.Checked, 'DWord')
        $k.SetValue('ExcludeDir',   $txtExDir.Text,          'String')
        $k.SetValue('ExcludeFile',  $txtExFile.Text,         'String')
        $k.SetValue('OutputPath',   $txtOut.Text,            'String')
        $k.Close()
    } catch { }
}

function Restore-Settings {
    try {
        $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($regPath)
        if (-not $k) { return }
        $txtPath.Text = [string]$k.GetValue('Path', '')
        $depth = [int]$k.GetValue('Depth', 5)
        $numDepth.Value = [Math]::Max($numDepth.Minimum, [Math]::Min($numDepth.Maximum, $depth))
        $chkFiles.Checked  = [bool]$k.GetValue('IncludeFiles', 1)
        $chkHidden.Checked = [bool]$k.GetValue('ShowHidden', 1)
        $txtExDir.Text  = [string]$k.GetValue('ExcludeDir',  'Lib,.git')
        $txtExFile.Text = [string]$k.GetValue('ExcludeFile', '*.bak*')
        $out = [string]$k.GetValue('OutputPath', '')
        if ($out) { $txtOut.Text = $out }
        $k.Close()
    } catch { }
}

# ---------------------------------------------------------------- aksi

function Show-Msg([string]$text, [string]$icon = 'Warning') {
    [void][System.Windows.Forms.MessageBox]::Show($text, 'PowerTree GUI', 'OK', $icon)
}

function Update-Preview {
    $root = $txtPath.Text.Trim().Trim('"')
    if (-not $root -or -not (Test-Path -LiteralPath $root -PathType Container)) {
        Show-Msg 'Folder tidak ditemukan. Pilih folder yang valid.'
        return $false
    }

    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    try {
        $lines = New-Object 'System.Collections.Generic.List[string]'
        $lines.Add((Resolve-Path -LiteralPath $root).ProviderPath)

        $skip = ''
        try { $skip = [System.IO.Path]::GetFullPath($txtOut.Text.Trim()) } catch { }

        Build-Tree -Path $root -Depth ([int]$numDepth.Value) `
            -ExcludeDir (Split-Patterns $txtExDir.Text) `
            -ExcludeFile (Split-Patterns $txtExFile.Text) `
            -IncludeFiles $chkFiles.Checked -ShowHidden $chkHidden.Checked `
            -SkipFull $skip -Lines $lines

        $txtPreview.Text = ($lines -join "`r`n")
        $lblStatus.Text  = "Preview diperbarui: $($lines.Count) baris."
        return $true
    } catch {
        Show-Msg "Gagal membuat tree: $($_.Exception.Message)" 'Error'
        return $false
    } finally {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
}

function Set-RootFolder([string]$path) {
    $txtPath.Text = $path
    $txtOut.Text  = Join-Path $path 'tree_output.txt'
    [void](Update-Preview)
}

function Save-Output {
    $out = $txtOut.Text.Trim().Trim('"')
    if (-not $out) { Show-Msg 'Tentukan lokasi file output.'; return $false }
    if (-not (Update-Preview)) { return $false }

    try {
        $full = [System.IO.Path]::GetFullPath($out)
        $dir  = Split-Path -Parent $full
        if ($dir -and -not (Test-Path -LiteralPath $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        # WriteAllText selalu menimpa file lama
        [System.IO.File]::WriteAllText($full, $txtPreview.Text, (New-Object System.Text.UTF8Encoding($true)))
        $lblStatus.Text = "Tersimpan: $full"
        return $true
    } catch {
        Show-Msg "Gagal menyimpan: $($_.Exception.Message)" 'Error'
        return $false
    }
}

$btnBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Pilih folder yang akan dibuat pohonnya'
    $dlg.ShowNewFolderButton = $false
    if ($txtPath.Text -and (Test-Path -LiteralPath $txtPath.Text -PathType Container)) {
        $dlg.SelectedPath = $txtPath.Text
    }
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        Set-RootFolder $dlg.SelectedPath
    }
})

$btnOutBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.SaveFileDialog
    $dlg.Filter = 'File teks (*.txt)|*.txt|Semua file (*.*)|*.*'
    $dlg.FileName = 'tree_output.txt'
    $dlg.OverwritePrompt = $false
    try {
        $d = Split-Path -Parent $txtOut.Text
        if ($d -and (Test-Path -LiteralPath $d)) { $dlg.InitialDirectory = $d }
    } catch { }
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtOut.Text = $dlg.FileName
    }
})

$btnPreview.Add_Click({ [void](Update-Preview) })

$btnSave.Add_Click({ [void](Save-Output) })

$btnCopy.Add_Click({
    if (-not $txtPreview.Text) { if (-not (Update-Preview)) { return } }
    [System.Windows.Forms.Clipboard]::SetText($txtPreview.Text)
    $lblStatus.Text = 'Tree disalin ke clipboard.'
})

$btnOpen.Add_Click({
    $out = $txtOut.Text.Trim().Trim('"')
    if ($out -and (Test-Path -LiteralPath $out -PathType Leaf)) {
        Start-Process -FilePath $out
    } else {
        Show-Msg 'File output belum ada. Klik "Simpan ke file" dulu.' 'Information'
    }
})

# Drag & drop folder ke kolom path
$txtPath.AllowDrop = $true
$txtPath.Add_DragEnter({
    if ($_.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) { $_.Effect = 'Copy' }
})
$txtPath.Add_DragDrop({
    $dropped = @($_.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop))
    if ($dropped.Count -gt 0) {
        $p = $dropped[0]
        if (Test-Path -LiteralPath $p -PathType Leaf) { $p = Split-Path -Parent $p }
        Set-RootFolder $p
    }
})

# Enter di kolom path = buat preview
$txtPath.Add_KeyDown({
    if ($_.KeyCode -eq 'Return') { $_.SuppressKeyPress = $true; [void](Update-Preview) }
})

# Simpan pengaturan saat aplikasi ditutup
$form.Add_FormClosing({ Save-Settings })

Restore-Settings
if ($txtPath.Text -and (Test-Path -LiteralPath $txtPath.Text -PathType Container)) {
    [void](Update-Preview)
}

[void]$form.ShowDialog()