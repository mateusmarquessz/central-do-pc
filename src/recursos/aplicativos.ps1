# Remoção de aplicativos que vieram com o Windows.

$script:BlocoRemoverApps = {
    param($Apps)
    foreach ($a in $Apps) {
        $erro = ''
        try { Remove-AppxPackage -Package $a.Completo -ErrorAction Stop } catch { $erro = $_.Exception.Message }
        [pscustomobject]@{ Nome = $a.Nome; Familia = $a.Familia; Sucesso = (-not $erro); Erro = $erro }
    }
}
