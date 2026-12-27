# Tela Histórico: tudo o que o app registrou nesta sessão.

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaLog {
    $ui.CaixaLog = New-Object System.Windows.Forms.TextBox
    $ui.CaixaLog.Multiline = $true; $ui.CaixaLog.ReadOnly = $true; $ui.CaixaLog.ScrollBars = 'Both'; $ui.CaixaLog.WordWrap = $false; $ui.CaixaLog.BorderStyle = 'None'
    $ui.CaixaLog.Dock = 'Fill'; $ui.CaixaLog.BackColor = $T::Cartao; $ui.CaixaLog.ForeColor = $T::Texto; $ui.CaixaLog.Font = New-Object System.Drawing.Font('Consolas', 9.5)
    $ui.CaixaLog.Add_HandleCreated({ [CentralDoPC.Tema]::Rolagem($this) })
    $bPas = New-Botao 'Abrir a pasta de relatórios' { Invoke-Seguro { Start-Process explorer.exe $script:PastaBase } }
    $bVer = New-Botao 'Procurar versão nova do app' { Invoke-Seguro { Start-BuscaVersao -Avisar } }
    [void](& $novaAba 'Histórico' 'Tudo o que o app verificou e mudou nesta sessão. As sessões anteriores e os relatórios ficam na pasta de relatórios.' (& $emoldurar $ui.CaixaLog) @($bPas, $bVer))
}
