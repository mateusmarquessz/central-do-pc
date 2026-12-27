# Saúde do PC: desgaste dos discos e erros que o Windows registrou nos últimos 30 dias. Só leitura, sem administrador.

$script:DiasSaude = 30

# O que os discos NVMe contam sobre si mesmos (SMART). Entra no mesmo pacote de monitor.ps1.
$script:CodigoMonitor += @'

namespace CentralDoPC {
// -1 = o disco não informa.
public sealed class SaudeDisco {
    public int Critico = -1; public double Usado = -1, Reserva = -1, ReservaMinima = -1, GravadoTB = -1, Horas = -1, ErrosDeDados = -1;
    public static SaudeDisco Ler(int numero) {
        var s = new SaudeDisco(); int p; var b = Disco.Registro(numero, out p); if (b == null) return s;
        s.Critico = b[p]; s.Reserva = b[p + 3]; s.ReservaMinima = b[p + 4]; s.Usado = b[p + 5];
        s.GravadoTB = BitConverter.ToUInt64(b, p + 48) * 512000.0 / 1e12; s.Horas = BitConverter.ToUInt64(b, p + 128); s.ErrosDeDados = BitConverter.ToUInt64(b, p + 160);
        return s;
    }
}
}
'@

# Junta os dados. Cada evento vira um objeto simples, com a data e os campos que interessam.
$script:BlocoSaude = {
    param([int]$Dias)
    $prazo = "TimeCreated[timediff(@SystemTime) <= $([long]$Dias * 86400000)]"
    $falhas = New-Object System.Collections.Generic.List[string]
    $ler = {
        param($registro, $tipo, $filtro)
        try {
            $r = New-Object System.Diagnostics.Eventing.Reader.EventLogReader (New-Object System.Diagnostics.Eventing.Reader.EventLogQuery($registro, 'LogName', "*[System[$prazo and ($filtro)]]"))
            try {
                while ($e = $r.ReadEvent()) {
                    $x = ([xml]$e.ToXml()).Event; $d = @{}; $n = 0
                    foreach ($c in @($x.EventData.Data)) { if ($null -eq $c) { continue }; if ($c -is [string]) { $d["$n"] = $c } else { $d["$n"] = $c.'#text'; if ($c.Name) { $d[$c.Name] = $c.'#text' } }; $n++ }
                    [pscustomobject]@{ Tipo = $tipo; Id = [int]$e.Id; Quando = $e.TimeCreated; Dados = $d }
                    $e.Dispose()
                }
            }
            finally { $r.Dispose() }
        }
        catch { $falhas.Add($tipo) }
    }
    $eventos = @(
        & $ler 'System' 'Queda' "Provider[@Name='Microsoft-Windows-Kernel-Power'] and EventID=41"
        & $ler 'System' 'TelaAzul' "Provider[@Name='Microsoft-Windows-WER-SystemErrorReporting'] and EventID=1001"
        & $ler 'System' 'Hardware' "Provider[@Name='Microsoft-Windows-WHEA-Logger'] and (EventID=17 or EventID=18 or EventID=19 or EventID=20 or EventID=46 or EventID=47)"
        & $ler 'System' 'Disco' "(Provider[@Name='disk'] and (EventID=7 or EventID=11 or EventID=51 or EventID=52 or EventID=153)) or ((Provider[@Name='Ntfs'] or Provider[@Name='Microsoft-Windows-Ntfs']) and EventID=55) or ((Provider[@Name='stornvme'] or Provider[@Name='storahci']) and (EventID=11 or EventID=129))"
        & $ler 'System' 'Video' "(Provider[@Name='Display'] and EventID=4101) or (Provider[@Name='nvlddmkm'] and (EventID=13 or EventID=14 or EventID=153))"
        & $ler 'System' 'Atualizacao' "Provider[@Name='Microsoft-Windows-WindowsUpdateClient'] and (EventID=19 or EventID=20)"
        & $ler 'Application' 'Programa' "(Provider[@Name='Application Error'] and EventID=1000) or (Provider[@Name='Application Hang'] and EventID=1002)"
    )
    $sistema = -1
    try { $sistema = [int](Get-Partition -DriveLetter $env:SystemDrive[0] -ErrorAction Stop).DiskNumber } catch { }
    $discos = @(foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue)) {
        $n = -1; if (-not [int]::TryParse([string]$d.DeviceId, [ref]$n)) { continue }
        [pscustomobject]@{ Nome = ([string]$d.FriendlyName).Trim(); Tipo = [string]$d.MediaType; Ligacao = [string]$d.BusType; GB = [math]::Round($d.Size / 1e9); Windows = [string]$d.HealthStatus; Sistema = $n -eq $sistema; Smart = [CentralDoPC.SaudeDisco]::Ler($n) }
    })
    $nota = $null
    try { $nota = (Get-CimInstance Win32_ReliabilityStabilityMetrics -ErrorAction Stop | Sort-Object TimeGenerated -Descending | Select-Object -First 1).SystemStabilityIndex } catch { }
    [pscustomobject]@{ Dias = $Dias; Eventos = $eventos; Discos = $discos; Nota = $nota; Falhas = $falhas.ToArray() }
}

function Format-Vezes([int]$N) { if ($N -eq 1) { '1 vez' } else { "$N vezes" } }

# Transforma os dados em situação e explicação.
function Get-ParecerSaude($s) {
    $add = { param($item, $tem, $nivel, $texto, $url = '') [pscustomobject]@{ Nome = $item; Tem = $tem; Nivel = $nivel; Texto = $texto; Url = $url } }
    $de = { param($tipo) @($s.Eventos | Where-Object Tipo -eq $tipo | Sort-Object Quando -Descending) }
    $quando = { param($l) "a última em $($l[0].Quando.ToString('dd/MM')) às $($l[0].Quando.ToString('HH:mm'))" }
    $nada = "Nenhum em $($s.Dias) dias"; $conf = 'confiabilidade'
    $semLer = { param($item) & $add $item 'Sem leitura' 'NaoVerificado' 'O Windows não deixou ler este registro.' }

    foreach ($d in $s.Discos | Sort-Object Sistema -Descending) {
        $m = $d.Smart; $nome = "$(if ($d.Tipo -eq 'HDD') { 'HD' } elseif ($d.Tipo -eq 'SSD') { 'SSD' } else { 'Disco' })$(if ($d.Sistema) { ' do Windows' })"
        $partes = @("$($d.Nome)$(if ($d.GB) { ", $($d.GB) GB" })"); if ($m.GravadoTB -ge 0) { $partes += "$($m.GravadoTB.ToString('0')) TB gravados" }; if ($m.Horas -gt 0) { $partes += "$($m.Horas.ToString('N0')) horas ligado" }
        $vida = if ($m.Usado -ge 0) { "Já usou $($m.Usado.ToString('0'))% da vida útil prevista pelo fabricante." } else { 'Este disco não informa o desgaste; o Windows diz que ele está saudável.' }
        $nivel, $texto = if ($d.Windows -eq 'Unhealthy' -or $m.Critico -gt 0 -or ($m.ReservaMinima -gt 0 -and $m.Reserva -lt $m.ReservaMinima)) { 'Desatualizado', 'O próprio disco avisou que está falhando. Copie seus arquivos para outro lugar hoje e troque o disco.' }
            elseif ($d.Windows -eq 'Warning' -or $m.ErrosDeDados -gt 0) { 'Atencao', "$(if ($m.ErrosDeDados -gt 0) { "Já teve $($m.ErrosDeDados.ToString('0')) erro(s) de leitura ou gravação." } else { 'O Windows pede atenção com este disco.' }) Mantenha uma cópia dos seus arquivos." }
            elseif ($m.Usado -ge 90) { 'Atencao', "$vida Planeje a troca e mantenha uma cópia dos seus arquivos." }
            elseif ($d.Windows -ne 'Healthy' -and $m.Usado -lt 0) { 'NaoVerificado', 'Este disco não informa a saúde dele.' }
            else { 'EmDia', $vida }
        & $add $nome ($partes -join ', ') $nivel $texto $(if ($script:Win10) { 'ms-settings:storagesense' } else { 'ms-settings:disksandvolumes' })
    }

    if ($s.Falhas -contains 'Queda') { & $semLer 'Desligamentos inesperados' }
    else {
        $azuis = @(& $de 'TelaAzul'); $comCodigo = @(& $de 'Queda' | Where-Object { [long]('0' + $_.Dados['BugcheckCode']) -gt 0 }); if ($comCodigo.Count -gt $azuis.Count) { $azuis = $comCodigo }
        $quedas = @(& $de 'Queda' | Where-Object { [long]('0' + $_.Dados['BugcheckCode']) -eq 0 })
        if ($azuis) { & $add 'Telas azuis' "$(Format-Vezes $azuis.Count), $(& $quando $azuis)" 'Desatualizado' 'O Windows parou por um erro grave. As causas mais comuns são driver, memória RAM e overclock. Comece atualizando os drivers.' 'aba:AbaDrivers' }
        else { & $add 'Telas azuis' $nada.Replace('Nenhum', 'Nenhuma') 'EmDia' 'O Windows não parou por erro grave.' }
        $dias = @($quedas | ForEach-Object { $_.Quando.Date } | Select-Object -Unique).Count
        if ($quedas) { & $add 'Desligamentos inesperados' "$(Format-Vezes $quedas.Count) em $dias dia$(if ($dias -ne 1) { 's' }), $(& $quando $quedas)" $(if ($dias -ge 3) { 'Desatualizado' } else { 'Atencao' }) 'O PC desligou sem encerrar o Windows. Acontece quando falta luz, quando ele trava ou quando se segura o botão de ligar. Se não foi nada disso, desconfie da memória, da fonte ou de aquecimento. A tela Teste de RAM ajuda a tirar a dúvida.' $conf }
        else { & $add 'Desligamentos inesperados' $nada 'EmDia' 'O PC sempre desligou do jeito certo.' }
    }
    if ($s.Falhas -contains 'Hardware') { & $semLer 'Erros de hardware' }
    else {
        $l = @(& $de 'Hardware'); $graves = @($l | Where-Object Id -in 18, 20)
        if ($l) { & $add 'Erros de hardware' "$(Format-Vezes $l.Count), $(& $quando $l)" $(if ($graves) { 'Desatualizado' } else { 'Atencao' }) $(if ($graves) { 'Uma peça falhou de verdade. Desfaça qualquer overclock (inclusive o perfil da memória) e veja a temperatura; se continuar, leve a uma assistência.' } else { 'O PC corrigiu sozinho, mas uma peça está errando. Se tiver overclock, desfaça e veja se para.' }) 'aba:AbaRam' }
        else { & $add 'Erros de hardware' $nada 'EmDia' 'Processador, memória e placas não acusaram erro.' }
    }
    if ($s.Falhas -contains 'Disco') { & $semLer 'Erros de disco' }
    else {
        $l = @(& $de 'Disco')
        if ($l) { & $add 'Erros de disco' "$(Format-Vezes $l.Count), $(& $quando $l)" $(if ($l.Count -ge 5) { 'Desatualizado' } else { 'Atencao' }) 'O Windows teve dificuldade para ler ou gravar. Pode ser o disco, o cabo ou um HD externo tirado sem ejetar. Mantenha uma cópia dos seus arquivos.' $conf }
        else { & $add 'Erros de disco' $nada 'EmDia' 'O Windows leu e gravou sem dificuldade.' }
    }
    if ($s.Falhas -contains 'Video') { & $semLer 'Erros da placa de vídeo' }
    else {
        $l = @(& $de 'Video')
        if ($l) { & $add 'Erros da placa de vídeo' "$(Format-Vezes $l.Count), $(& $quando $l)" $(if ($l.Count -ge 5) { 'Desatualizado' } else { 'Atencao' }) 'O driver de vídeo parou e o Windows precisou reiniciar ele. Atualize o driver e desfaça overclock da placa.' 'aba:AbaDrivers' }
        else { & $add 'Erros da placa de vídeo' $nada 'EmDia' 'O driver de vídeo não parou nenhuma vez.' }
    }
    if ($s.Falhas -contains 'Programa') { & $semLer 'Programas que travaram' }
    else {
        $l = @(& $de 'Programa'); $g = @($l | Group-Object { $_.Dados['0'] } | Sort-Object Count -Descending)
        if ($l) { & $add 'Programas que travaram' (($g | Select-Object -First 3 | ForEach-Object { "$($_.Name) ($($_.Count))" }) -join ', ') $(if ($g[0].Count -ge 5) { 'Atencao' } else { 'NaoVerificado' }) $(if ($g[0].Count -ge 5) { "O $($g[0].Name) trava com frequência. Atualize ou reinstale esse programa." } else { "Foram $($l.Count) em $($s.Dias) dias. Um travamento de vez em quando é normal." }) $conf }
        else { & $add 'Programas que travaram' $nada 'EmDia' 'Nenhum programa fechou por erro.' }
    }
    if ($s.Falhas -contains 'Atualizacao') { & $semLer 'Atualizações do Windows' }
    else {
        # Aplicativos da Loja falham quando estão abertos e tentam de novo sozinhos: não contam. O resto só conta se não deu certo depois.
        $l = @(& $de 'Atualizacao' | Where-Object { $_.Dados['serviceGuid'] -notlike '*855e8a7c-ecb4-4ca3-b045-1dfa50104289*' })
        $ruins = @($l | Where-Object Id -eq 20 | Where-Object { $f = $_; -not ($l | Where-Object { $_.Id -eq 19 -and $_.Quando -gt $f.Quando -and $_.Dados['updateTitle'] -eq $f.Dados['updateTitle'] }) } | Group-Object { $_.Dados['updateTitle'] })
        if ($ruins) { & $add 'Atualizações do Windows' "$($ruins.Count) não instalada$(if ($ruins.Count -ne 1) { 's' })" 'Atencao' "Falhou: $($ruins[0].Name). Abra o Windows Update e tente de novo." 'ms-settings:windowsupdate' }
        else { & $add 'Atualizações do Windows' 'Sem falhas pendentes' 'EmDia' 'O que foi baixado acabou instalado.' 'ms-settings:windowsupdate' }
    }
}
