# Teste de internet: ping, perda de pacotes e velocidade. Só mede, não muda nada na rede.

# O ping vai ao roteador e a um servidor público ao mesmo tempo: assim dá para saber se o problema está em casa ou no provedor.
# A velocidade é medida com o servidor de testes da Cloudflare, o mesmo do site speed.cloudflare.com. Nada do PC é enviado, só dados sem sentido.
$script:CodigoInternet = @'
using System; using System.Collections.Generic; using System.Diagnostics; using System.IO; using System.Net; using System.Net.NetworkInformation; using System.Threading; using System.Threading.Tasks;
namespace CentralDoPC {
// -1 = não deu para medir.
public sealed class Pings { public double Media = -1, Variacao = -1, Perda = 100, Pior = -1; public int Enviados; }
public sealed class TesteInternet {
    public string[] Alvos = { "1.1.1.1", "8.8.8.8" }; public string Servidor = "https://speed.cloudflare.com";
    public int Quantos = 50, Segundos = 7; public long LimiteBaixar = 400000000, LimiteEnviar = 150000000;
    public volatile string Etapa = "Procurando a conexão"; public volatile bool Cancelar; public string ErroVelocidade = "";
    public bool TemRede, SemFio; public double Enlace = -1; public string Roteador = "";
    public Pings Casa, Fora; public double PingOcupado = -1, Baixar = -1, Enviar = -1; long bytes; public long Usados;

    public void Rodar(bool velocidade) {
        AcharRede(); if (!TemRede) return;
        Etapa = "Medindo o ping e a perda de pacotes";
        var casa = Roteador == "" ? null : Task.Factory.StartNew(() => Pingar(Roteador, Quantos, 100), TaskCreationOptions.LongRunning);
        foreach (var a in Alvos) { Fora = Pingar(a, Quantos, 100); if (Fora.Perda < 100 || Cancelar) break; }   // um servidor fora do ar não é perda sua
        if (casa != null) Casa = casa.Result;
        if (!velocidade || Cancelar) return;
        Etapa = "Medindo a velocidade de download";
        var ocupado = Task.Factory.StartNew(() => Pingar(Alvos[0], Segundos * 5 - 5, 200), TaskCreationOptions.LongRunning);   // o ping enquanto a internet está cheia
        Baixar = Medir(false, LimiteBaixar); var p = ocupado.Result; if (Baixar > 0) PingOcupado = p.Media;
        if (Cancelar || Baixar < 0) return;
        Etapa = "Medindo a velocidade de envio"; Enviar = Medir(true, LimiteEnviar);
    }
    void AcharRede() {
        foreach (var n in NetworkInterface.GetAllNetworkInterfaces()) {
            if (n.OperationalStatus != OperationalStatus.Up || n.NetworkInterfaceType == NetworkInterfaceType.Loopback) continue;
            foreach (var g in n.GetIPProperties().GatewayAddresses) {
                if (g.Address.AddressFamily != System.Net.Sockets.AddressFamily.InterNetwork || g.Address.Equals(IPAddress.Any)) continue;
                TemRede = true; SemFio = n.NetworkInterfaceType == NetworkInterfaceType.Wireless80211; Enlace = n.Speed / 1e6; Roteador = g.Address.ToString(); return;
            }
        }
        TemRede = NetworkInterface.GetIsNetworkAvailable();
    }
    public Pings Pingar(string alvo, int quantos, int pausa) {
        var r = new Pings(); var t = new List<double>(); double soma = 0, saltos = 0;
        using (var p = new Ping()) for (int i = 0; i < quantos && !Cancelar; i++) {
            var s = Stopwatch.StartNew(); r.Enviados++;
            try { var o = p.Send(alvo, 1000); if (o.Status == IPStatus.Success) t.Add(Math.Min(o.RoundtripTime + 0.0, s.Elapsed.TotalMilliseconds)); } catch (PingException) { }
            if (i == 9 && t.Count == 0) { r.Enviados = 10; break; }   // não responde a ping: não adianta insistir
            int falta = pausa - (int)s.ElapsedMilliseconds; if (falta > 0) Thread.Sleep(falta);
        }
        if (t.Count == 0) return r;
        for (int i = 0; i < t.Count; i++) { soma += t[i]; r.Pior = Math.Max(r.Pior, t[i]); if (i > 0) saltos += Math.Abs(t[i] - t[i - 1]); }
        r.Media = soma / t.Count; r.Variacao = t.Count > 1 ? saltos / (t.Count - 1) : 0; r.Perda = 100.0 * (r.Enviados - t.Count) / r.Enviados; return r;
    }
    // Quatro conexões ao mesmo tempo. O começo não conta, porque a velocidade ainda está subindo.
    double Medir(bool enviar, long limite) {
        bytes = 0; bool fim = false; long cada = Math.Min(25000000, limite / 4), reservado = 0;   // cada envio reserva a sua parte antes de sair: a soma nunca passa do limite
        var pedidos = new HttpWebRequest[4]; var linhas = new Thread[4]; var relogio = Stopwatch.StartNew(); long marca = 0; double tMarca = 0, total = 0; ErroVelocidade = "";
        for (int k = 0; k < 4; k++) {
            int n = k; linhas[n] = new Thread(delegate() {
                var b = new byte[65536]; if (enviar) new Random(n + 1).NextBytes(b);
                try { while (!fim && !Cancelar && (enviar ? Interlocked.Add(ref reservado, cada) <= limite : Interlocked.Read(ref bytes) < limite)) {
                    var q = pedidos[n] = (HttpWebRequest)WebRequest.Create(Servidor + (enviar ? "/__up" : "/__down?bytes=" + cada));
                    q.ServicePoint.ConnectionLimit = 16; q.ServicePoint.Expect100Continue = false; q.Timeout = 10000; q.ReadWriteTimeout = 10000;
                    if (enviar) {
                        q.Method = "POST"; q.ContentType = "application/octet-stream"; q.ContentLength = cada; q.AllowWriteStreamBuffering = false;
                        using (var s = q.GetRequestStream()) for (long f = cada; f > 0 && !fim; ) { int m = (int)Math.Min(f, b.Length); s.Write(b, 0, m); f -= m; Interlocked.Add(ref bytes, m); }
                    }
                    using (var o = q.GetResponse()) using (var s = o.GetResponseStream()) { int m; while (!fim && (enviar || Interlocked.Read(ref bytes) < limite) && (m = s.Read(b, 0, b.Length)) > 0) if (!enviar) Interlocked.Add(ref bytes, m); if (!enviar) q.Abort(); }
                } } catch (Exception e) { if (!fim && !Cancelar) ErroVelocidade = e.Message; }
            }) { IsBackground = true }; linhas[n].Start();
        }
        while (relogio.Elapsed.TotalSeconds < Segundos && !Cancelar) {
            Thread.Sleep(50); bool vivo = false; foreach (var l in linhas) vivo |= l.IsAlive;
            total = relogio.Elapsed.TotalSeconds; if (tMarca == 0 && total >= 1.5) { tMarca = total; marca = Interlocked.Read(ref bytes); }
            if (!vivo) break;
        }
        long tudo = Interlocked.Read(ref bytes); fim = true; Usados += tudo;
        foreach (var q in pedidos) if (q != null) try { q.Abort(); } catch { }
        foreach (var l in linhas) l.Join(2000);
        if (tudo < 100000) { if (ErroVelocidade == "") ErroVelocidade = "Nada chegou a tempo."; return -1; }
        ErroVelocidade = "";
        return total - tMarca > 1 && tMarca > 0 ? (tudo - marca) * 8 / 1e6 / (total - tMarca) : tudo * 8 / 1e6 / total;
    }
}
}
'@

# O teste fica em $Estado enquanto roda, para a tela mostrar os números conforme chegam.
$script:BlocoInternet = {
    param($Codigo, $Estado, [bool]$Velocidade)
    if (-not ('CentralDoPC.TesteInternet' -as [type])) { Add-Type -TypeDefinition $Codigo }
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $Estado.Teste = New-Object CentralDoPC.TesteInternet
    $Estado.Teste.Rodar($Velocidade)
}

function Format-Mbps([double]$V) { if ($V -lt 0) { [string][char]0x2013 } elseif ($V -ge 1000) { "$(($V / 1000).ToString('0.0#')) Gbps" } elseif ($V -ge 10) { "$($V.ToString('0')) Mbps" } else { "$($V.ToString('0.0')) Mbps" } }
function Format-Ms([double]$V) { if ($V -lt 0) { [string][char]0x2013 } elseif ($V -lt 1) { 'menos de 1 ms' } else { "$($V.ToString('0')) ms" } }

# Transforma as medidas em situação e explicação, uma linha para cada coisa medida.
function Get-ParecerInternet($t) {
    $add = { param($item, $tem, $nivel, $texto) [pscustomobject]@{ Nome = $item; Tem = $tem; Nivel = $nivel; Texto = $texto } }
    if (-not $t.TemRede) { & $add 'Conexão' 'Sem internet' 'Desatualizado' 'O PC não está ligado a nenhuma rede. Confira o cabo ou o Wi-Fi.'; return }
    $casa = $t.Casa; $fora = $t.Fora; $mudo = -not $fora -or $fora.Media -lt 0
    $lento = -not $t.SemFio -and $t.Enlace -gt 0 -and $t.Enlace -le 100 -and $t.Baixar -ge 80
    $enlace = if ($t.Enlace -gt 0) { ", ligação de $(Format-Mbps $t.Enlace)" }
    if ($t.SemFio) { & $add 'Conexão' "Wi-Fi$enlace" 'NaoVerificado' 'Para jogar, o cabo costuma ser mais estável que o Wi-Fi.' }
    else { & $add 'Conexão' "Cabo$enlace" $(if ($lento) { 'Atencao' } else { 'EmDia' }) $(if ($lento) { 'O cabo ou a porta está limitando em 100 Mbps. Um cabo Cat 5e ou melhor pode liberar mais.' } else { 'Ligado por cabo, o jeito mais estável.' }) }

    $casaRuim = $casa -and $casa.Media -ge 0 -and ($casa.Perda -gt 0 -or $casa.Media -gt 15)
    if ($casa) {
        if ($casa.Media -lt 0) { & $add 'Do PC até o roteador' 'Não responde' 'NaoVerificado' 'Este roteador não responde a ping. Isso é comum e não é defeito.' }
        else { & $add 'Do PC até o roteador' "$(Format-Ms $casa.Media), $($casa.Perda.ToString('0'))% de perda" $(if ($casa.Perda -gt 2 -or $casa.Media -gt 50) { 'Desatualizado' } elseif ($casaRuim) { 'Atencao' } else { 'EmDia' }) $(if ($casaRuim) { 'Há falha dentro de casa: cabo, Wi-Fi fraco ou roteador. Comece por aqui.' } else { 'Dentro de casa está tudo bem.' }) }
    }
    if ($mudo) {
        if ($t.Baixar -gt 0) { & $add 'Ping' 'Bloqueado nesta rede' 'NaoVerificado' 'A internet funciona, mas a rede não deixa medir o ping.' }
        else { & $add 'Ping' 'Sem resposta' 'Desatualizado' 'O PC está na rede, mas não chega à internet. Reinicie o roteador; se não voltar, fale com o provedor.' }
    }
    else {
        & $add 'Ping' (Format-Ms $fora.Media) $(if ($fora.Media -le 40) { 'EmDia' } elseif ($fora.Media -le 100) { 'Atencao' } else { 'Desatualizado' }) `
            $(if ($fora.Media -le 40) { 'Resposta rápida. O ping de um jogo também depende de onde fica o servidor dele.' } elseif ($fora.Media -le 100) { 'Dá para jogar, mas jogos rápidos sentem.' } else { 'Alto: jogos online vão ter atraso.' })
        & $add 'Perda de pacotes' "$($fora.Perda.ToString('0'))% de $($fora.Enviados) pacotes" $(if ($fora.Perda -le 0) { 'EmDia' } elseif ($fora.Perda -le 2) { 'Atencao' } else { 'Desatualizado' }) `
            $(if ($fora.Perda -le 0) { 'Nada se perdeu no caminho.' } elseif ($casaRuim) { 'É o que causa travadas e teleporte em jogos. Veja primeiro a ligação com o roteador.' } else { 'É o que causa travadas e teleporte em jogos. Repita o teste; se continuar, mostre ao provedor.' })
        & $add 'Variação do ping' (Format-Ms $fora.Variacao) $(if ($fora.Variacao -le 10) { 'EmDia' } elseif ($fora.Variacao -le 30) { 'Atencao' } else { 'Desatualizado' }) `
            $(if ($fora.Variacao -le 10) { 'O ping fica estável.' } else { "O ping oscila; o pior foi $(Format-Ms $fora.Pior). Em jogos, isso incomoda mais que um ping alto e parado." })
        if ($t.PingOcupado -ge 0) {
            $sobe = $t.PingOcupado - $fora.Media
            & $add 'Ping com a internet ocupada' (Format-Ms $t.PingOcupado) $(if ($sobe -le 30) { 'EmDia' } elseif ($sobe -le 100) { 'Atencao' } else { 'Desatualizado' }) `
                $(if ($sobe -le 30) { 'Dá para jogar mesmo com alguém baixando algo.' } else { 'Sobe quando alguém baixa ou assiste algo. Pause downloads ao jogar, ou ligue a prioridade (QoS) no roteador.' })
        }
    }
    if ($t.ErroVelocidade) { & $add 'Velocidade' 'Não deu para medir' 'NaoVerificado' 'O servidor do teste não respondeu. Tente de novo daqui a pouco.' }
    if ($t.Baixar -ge 0) {
        & $add 'Download' (Format-Mbps $t.Baixar) $(if ($t.Baixar -ge 50) { 'EmDia' } elseif ($t.Baixar -ge 10) { 'Atencao' } else { 'Desatualizado' }) `
            $(if ($t.Baixar -ge 50) { "Um jogo de 50 GB baixa em uns $([math]::Max(1, [math]::Round(400000 / $t.Baixar / 60))) minutos. Compare com o que você contratou." } elseif ($t.Baixar -ge 10) { 'Serve para vídeos e jogos, com pouca folga para várias pessoas.' } else { 'Baixo: vídeos em alta qualidade podem travar.' })
    }
    if ($t.Enviar -ge 0) {
        & $add 'Envio' (Format-Mbps $t.Enviar) $(if ($t.Enviar -ge 10) { 'EmDia' } elseif ($t.Enviar -ge 3) { 'Atencao' } else { 'Desatualizado' }) `
            $(if ($t.Enviar -ge 10) { 'Bom para chamadas de vídeo e transmissões.' } elseif ($t.Enviar -ge 3) { 'Serve para chamadas de vídeo; para transmitir, use qualidade menor.' } else { 'Baixo: chamadas de vídeo podem falhar.' })
    }
}

# Uma frase para quem só quer saber se está boa.
function Get-ConclusaoInternet($Linhas) {
    $ruins = @($Linhas | Where-Object Nivel -eq 'Desatualizado'); $medios = @($Linhas | Where-Object Nivel -eq 'Atencao')
    if ($ruins) { @("Tem problema: $((($ruins + $medios).Nome | Select-Object -First 3) -join ', ').", 'Desatualizado') }
    elseif ($medios) { @("Funciona, mas vale olhar: $(($medios.Nome | Select-Object -First 3) -join ', ').", 'Atencao') }
    else { @('Sua internet está boa.', 'EmDia') }
}
