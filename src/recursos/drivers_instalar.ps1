# Instalação dos drivers confirmados.

# Baixa e instala pelo Windows Update, um driver por vez (roda na janela de administrador).
function Install-Drivers([object[]]$Itens) {
    Write-Log 'Localizando os drivers escolhidos no Windows Update...'
    $sessao = New-Object -ComObject Microsoft.Update.Session
    $sessao.ClientApplicationID = $script:NomeApp
    $busca = $sessao.CreateUpdateSearcher()
    $busca.ServerSelection = 2    # 2 = servidores oficiais do Windows Update
    $busca.Online = $true
    $porId = @{}
    foreach ($u in $busca.Search("IsInstalled=0 and Type='Driver' and IsHidden=0").Updates) { $porId[[string]$u.Identity.UpdateID] = $u }

    $n = 0
    foreach ($item in $Itens) {
        $n++
        $r = [pscustomobject]@{
            UpdateID = [string]$item.UpdateID; Titulo = [string]$item.Titulo; Dispositivo = [string]$item.Dispositivo
            VersaoAnterior = [string]$item.VersaoInstalada; VersaoNova = [string]$item.VersaoNova
            Sucesso = $false; Resultado = ''; Codigo = ''; Reinicio = $false
        }
        try {
            $u = $porId[$r.UpdateID]
            if (-not $u) { throw 'Não encontrado no Windows Update (pode já ter sido instalado).' }
            $colecao = New-Object -ComObject Microsoft.Update.UpdateColl
            if (-not $u.EulaAccepted) { [void]$u.AcceptEula() }
            [void]$colecao.Add($u)
            if (-not $u.IsDownloaded) {
                Write-Log "[$n/$($Itens.Count)] Baixando: $($u.Title)"
                $baixador = $sessao.CreateUpdateDownloader()
                $baixador.Updates = $colecao
                $rd = $baixador.Download()
                if ($rd.ResultCode -notin 2, 3) { $r.Codigo = ConvertTo-Hex $rd.HResult; throw "Falha no download: $(Get-TextoResultadoWU $rd.ResultCode)" }
            }
            Write-Log "[$n/$($Itens.Count)] Instalando: $($u.Title)"
            $instalador = $sessao.CreateUpdateInstaller()
            $instalador.Updates = $colecao
            $ri = $instalador.Install()
            $r.Resultado = Get-TextoResultadoWU $ri.ResultCode
            $r.Codigo = ConvertTo-Hex $ri.GetUpdateResult(0).HResult
            $r.Sucesso = ($ri.ResultCode -in 2, 3)
            $r.Reinicio = [bool]$ri.RebootRequired
        }
        catch { $r.Resultado = $_.Exception.Message }
        Write-Log "[$n/$($Itens.Count)] $($r.Titulo): $($r.Resultado) $($r.Codigo)" $(if ($r.Sucesso) { 'OK' } else { 'ERRO' })
        $r
    }
}

function Start-Instalacao([object[]]$Itens) {
    Write-Log "Instalar $($Itens.Count) driver(s), confirmado pelo usuário:"
    foreach ($l in $Itens) { Write-Log "  - $($l.Dispositivo): $($l.VersaoInstalada) -> $($l.VersaoNova) | $($l.Titulo)" }
    $envio = @($Itens | ForEach-Object { [ordered]@{ UpdateID = $_.UpdateID; Titulo = $_.Titulo; Dispositivo = $_.Dispositivo; VersaoInstalada = $_.VersaoInstalada; VersaoNova = $_.VersaoNova } })
    if (-not (Start-Elevado 'drivers' $envio $Itens)) {
        [void](Show-Mensagem 'A permissão de administrador não foi concedida. Nada foi instalado.' 'Warning')
    }
}

function Complete-Drivers([object[]]$Originais, $Res) {
    $script:PontosRestauracao.Add([string]$Res.PontoMensagem)
    $feitos = @($Res.Itens | Where-Object { $_ })
    foreach ($i in $feitos) {
        $script:Instalacoes.Add($i)
        if (-not $i.Sucesso) { continue }
        $o = $Originais | Where-Object { $_.UpdateID -eq $i.UpdateID } | Select-Object -First 1
        if ($o -and $o.DeviceID) { $script:IdsAtualizados[$o.DeviceID] = $true }
        $script:AtualizacoesWU = @($script:AtualizacoesWU | Where-Object { $_.UpdateID -ne $i.UpdateID })
    }
    $falhas = @($feitos | Where-Object { -not $_.Sucesso })
    $txt = "Drivers instalados: $($feitos.Count - $falhas.Count)`nFalhas: $($falhas.Count)"
    if ($falhas) { $txt += "`n`n" + (($falhas | ForEach-Object { "• $($_.Dispositivo): $($_.Resultado)" }) -join "`n") }
    [void](Show-Mensagem "$txt`n`n$($Res.PontoMensagem)" $(if ($falhas) { 'Warning' } else { 'Information' }))
    if (@($feitos | Where-Object { $_.Reinicio }).Count) {
        $r = Show-Mensagem "É preciso REINICIAR o computador para terminar.`n`nReiniciar agora? Salve seus arquivos antes: o reinício acontece em 60 segundos (para cancelar: Win+R > shutdown /a)." 'Question' 'YesNo'
        if ($r -eq 'Yes') { Write-Log 'Usuário escolheu reiniciar agora.'; & shutdown.exe /r /t 60 /c 'Reinício para concluir a instalação de drivers (Central do PC).' }
        else { Write-Log 'Reinício pendente.' 'AVISO' }
    }
    Start-Analise
}
