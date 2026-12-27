# Limpeza de espaço: mede e apaga só sobras conhecidas, e mostra o que mais ocupa o disco.

# Percorre as pastas. Nunca segue atalhos de pasta (que podem levar a outro lugar) e pula o que estiver em uso.
$script:CodigoLimpador = @'
using System; using System.IO; using System.Collections.Generic; using System.Runtime.InteropServices;
namespace CentralDoPC {
public sealed class Contagem { public long Bytes; public int Arquivos, Presos; }
public static class Limpador {
    [StructLayout(LayoutKind.Sequential)] struct INFO { public int cb; public long Tamanho, Itens; }
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHQueryRecycleBin(string raiz, ref INFO i);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHEmptyRecycleBin(IntPtr janela, string raiz, uint opcoes);
    const int Nuvem = 0x1000 | 0x40000 | 0x400000;   // arquivos do OneDrive que estão só na internet não ocupam o disco

    public static Contagem Medir(string pasta, DateTime antesDe, string[] pular) {
        var c = new Contagem(); var d = new DirectoryInfo(pasta);
        if (d.Exists && !Atalho(d)) Percorrer(d, antesDe, false, new HashSet<string>(pular ?? new string[0], StringComparer.OrdinalIgnoreCase), c);
        return c;
    }
    // Apaga o que há DENTRO da pasta; a pasta em si fica.
    public static Contagem Limpar(string pasta, DateTime antesDe) {
        var c = new Contagem(); var d = new DirectoryInfo(pasta);
        if (d.Exists && !Atalho(d)) Percorrer(d, antesDe, true, new HashSet<string>(), c);
        return c;
    }
    static bool Atalho(FileSystemInfo i) { return (i.Attributes & FileAttributes.ReparsePoint) != 0; }
    static bool Antigo(FileSystemInfo i, DateTime lim) { return i.LastWriteTime < lim && i.CreationTime < lim; }
    static void Percorrer(DirectoryInfo d, DateTime lim, bool apagar, HashSet<string> pular, Contagem c) {
        FileSystemInfo[] itens;
        try { itens = d.GetFileSystemInfos(); } catch { return; }
        foreach (var i in itens) {
            try {
                if (Atalho(i)) continue;
                var sub = i as DirectoryInfo;
                if (sub != null) {
                    if (pular.Contains(sub.FullName)) continue;
                    bool velha = Antigo(sub, lim);   // vê antes, porque apagar um arquivo muda a data da pasta
                    Percorrer(sub, lim, apagar, pular, c);
                    if (apagar && velha) try { sub.Delete(false); } catch { }   // só sai se tiver ficado vazia
                    continue;
                }
                if (((int)i.Attributes & Nuvem) != 0 || !Antigo(i, lim)) continue;
                long t = ((FileInfo)i).Length;
                if (apagar) try { i.Delete(); } catch { c.Presos++; continue; }
                c.Bytes += t; c.Arquivos++;
            } catch { }
        }
    }
    public static Contagem Lixeira() {
        var i = new INFO(); i.cb = Marshal.SizeOf(typeof(INFO)); var c = new Contagem();
        if (SHQueryRecycleBin(null, ref i) == 0) { c.Bytes = i.Tamanho; c.Arquivos = (int)Math.Min(i.Itens, int.MaxValue); }
        return c;
    }
    public static bool EsvaziarLixeira() { return SHEmptyRecycleBin(IntPtr.Zero, null, 7) == 0; }   // 7 = sem perguntar de novo, sem janela, sem som
}
}
'@
function Initialize-Limpador { if (-not ('CentralDoPC.Limpador' -as [type])) { Add-Type -TypeDefinition $script:CodigoLimpador } }

# A lista fixa do que pode ser limpo. Medir e apagar usam esta mesma lista; nenhuma pasta vem de fora dela.
$script:CodigoLimpeza = {
    function Get-AlvosLimpeza {
        $l = $env:LOCALAPPDATA; $r = $env:APPDATA
        if (-not $l -or -not $r) { throw 'O Windows não informou as pastas do seu usuário.' }
        $low = Join-Path (Split-Path $l) 'LocalLow'
        $perfis = {
            param($base)
            foreach ($p in @(Get-ChildItem -LiteralPath (Join-Path $l $base) -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(Default|Profile \d+)$' })) {
                foreach ($c in 'Cache', 'Code Cache', 'GPUCache') { Join-Path $p.FullName $c }
            }
        }
        $navegador = 'Cópias de imagens e páginas já visitadas. Senhas, histórico e logins ficam.'
        $lento = 'Os sites abrem um pouco mais devagar na primeira vez.'
        $lista = @(
            @{ Id = 'temp'; Nome = 'Arquivos temporários'; Faz = 'Sobras de programas e instaladores, com mais de 7 dias.'; Efeito = 'Nenhum conhecido.'; Marcado = $true; Dias = 7; Pastas = @("$l\Temp") }
            @{ Id = 'erros'; Nome = 'Relatórios de erro'; Faz = 'Gravados quando um programa trava. Só servem para investigar o travamento.'; Efeito = 'Nenhum no uso normal.'; Marcado = $true
                Pastas = @("$l\CrashDumps", "$l\Microsoft\Windows\WER\ReportArchive", "$l\Microsoft\Windows\WER\ReportQueue") }
            @{ Id = 'video'; Nome = 'Cache da placa de vídeo'; Faz = 'Partes dos jogos que a placa já preparou.'; Efeito = 'Os jogos podem demorar e engasgar na primeira vez, até refazer. Limpe só se tiver defeito na imagem.'
                Pastas = @("$l\NVIDIA\DXCache", "$l\NVIDIA\GLCache", "$low\NVIDIA\PerDriverVersion\DXCache", "$l\AMD\DxCache", "$l\AMD\DxcCache", "$l\AMD\VkCache", "$low\Intel\ShaderCache", "$l\D3DSCache") }
            @{ Id = 'chrome'; Nome = 'Cache do Google Chrome'; Faz = $navegador; Efeito = $lento; Processo = 'chrome'; Pastas = @(& $perfis 'Google\Chrome\User Data') }
            @{ Id = 'edge'; Nome = 'Cache do Microsoft Edge'; Faz = $navegador; Efeito = $lento; Processo = 'msedge'; Pastas = @(& $perfis 'Microsoft\Edge\User Data') }
            @{ Id = 'brave'; Nome = 'Cache do Brave'; Faz = $navegador; Efeito = $lento; Processo = 'brave'; Pastas = @(& $perfis 'BraveSoftware\Brave-Browser\User Data') }
            @{ Id = 'firefox'; Nome = 'Cache do Firefox'; Faz = $navegador; Efeito = $lento; Processo = 'firefox'
                Pastas = @(Get-ChildItem -LiteralPath "$l\Mozilla\Firefox\Profiles" -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName 'cache2' }) }
            @{ Id = 'discord'; Nome = 'Cache do Discord'; Faz = 'Cópias de imagens das conversas. As conversas e o login ficam.'; Efeito = 'As imagens carregam de novo.'; Processo = 'Discord'
                Pastas = @("$r\discord\Cache", "$r\discord\Code Cache", "$r\discord\GPUCache") }
            @{ Id = 'lixeira'; Nome = 'Lixeira'; Faz = 'Tudo o que você já excluiu, em todos os discos.'; Efeito = 'Não dá mais para restaurar. Olhe a Lixeira antes.'; Pastas = @() }
        )
        # Temporário só conta como sobra se for mais velho que 7 dias e que qualquer programa aberto agora.
        $sessao = (Get-Process -Id $PID).SessionId
        $abertura = Get-Process | Where-Object { $_.SessionId -eq $sessao } | ForEach-Object { try { $_.StartTime } catch { } } | Sort-Object | Select-Object -First 1
        foreach ($x in $lista) {
            $pastas = @($x.Pastas | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) })
            if (-not $pastas -and $x.Id -ne 'lixeira') { continue }
            $limite = [datetime]::MaxValue
            if ($x.Dias) { $limite = (Get-Date).AddDays(-$x.Dias); if ($abertura -and $abertura -lt $limite) { $limite = $abertura } }
            [pscustomobject]@{ Id = $x.Id; Nome = $x.Nome; Faz = $x.Faz; Efeito = $x.Efeito; Marcado = [bool]$x.Marcado; Pastas = $pastas; Limite = $limite; Processo = $x.Processo
                Aberto = [bool]($x.Processo -and (Get-Process -Name $x.Processo -ErrorAction SilentlyContinue)); Bytes = [long]0; Arquivos = 0 }
        }
    }
}

$script:BlocoMedirLimpeza = {
    param($Codigo, $CodigoLimpador)
    if (-not ('CentralDoPC.Limpador' -as [type])) { Add-Type -TypeDefinition $CodigoLimpador }
    . ([scriptblock]::Create($Codigo))
    foreach ($x in Get-AlvosLimpeza) {
        $cs = if ($x.Id -eq 'lixeira') { [CentralDoPC.Limpador]::Lixeira() } else { foreach ($p in $x.Pastas) { [CentralDoPC.Limpador]::Medir($p, $x.Limite, $null) } }
        foreach ($c in $cs) { $x.Bytes += $c.Bytes; $x.Arquivos += $c.Arquivos }
        $x
    }
}

# Recebe só os nomes dos itens confirmados; as pastas vêm da lista fixa.
$script:BlocoLimpar = {
    param($Codigo, [string[]]$Ids)
    . ([scriptblock]::Create($Codigo))
    foreach ($x in Get-AlvosLimpeza) {
        if ($Ids -notcontains $x.Id) { continue }
        $r = [pscustomobject]@{ Nome = $x.Nome; Bytes = [long]0; Arquivos = 0; Presos = 0; Aviso = '' }
        if ($x.Aberto) { $r.Aviso = 'o programa foi aberto, então não mexi' }
        elseif ($x.Id -eq 'lixeira') {
            $c = [CentralDoPC.Limpador]::Lixeira()
            if ([CentralDoPC.Limpador]::EsvaziarLixeira()) { $r.Bytes = $c.Bytes; $r.Arquivos = $c.Arquivos } else { $r.Aviso = 'o Windows não deixou esvaziar' }
        }
        else { foreach ($p in $x.Pastas) { $c = [CentralDoPC.Limpador]::Limpar($p, $x.Limite); $r.Bytes += $c.Bytes; $r.Arquivos += $c.Arquivos; $r.Presos += $c.Presos } }
        $r
    }
}

# O que mais ocupa espaço: jogos da Steam e da Epic, e pastas a partir de 1 GB. Só olha, não apaga nada.
$script:BlocoEspaco = {
    param([double]$MinimoGB)
    $pular = New-Object System.Collections.Generic.List[string]
    $itens = New-Object System.Collections.Generic.List[object]
    $novo = { param($nome, $pasta, $bytes, $tipo, $uso) $itens.Add([pscustomobject]@{ Nome = $nome; Pasta = $pasta; GB = [math]::Round($bytes / 1GB, 1); Tipo = $tipo; Uso = $uso }) }
    $ler = { param($arq) try { [System.IO.File]::ReadAllText($arq, [System.Text.Encoding]::UTF8) } catch { '' } }

    $steam = [string](Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if ($steam) {
        $steam = $steam.Replace('/', '\')
        $libs = @($steam) + @([regex]::Matches((& $ler "$steam\steamapps\libraryfolders.vdf"), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value.Replace('\\', '\') })
        foreach ($lib in $libs | Sort-Object -Unique) {
            $pular.Add("$lib\steamapps\common")   # os jogos já entram um a um, pelo tamanho que a Steam informa
            foreach ($f in @(Get-ChildItem -LiteralPath "$lib\steamapps" -Filter 'appmanifest_*.acf' -ErrorAction SilentlyContinue)) {
                $t = & $ler $f.FullName
                $v = { param($campo) [regex]::Match($t, "`"$campo`"\s+`"([^`"]*)`"").Groups[1].Value }
                $jogado = [long]('0' + (& $v 'LastPlayed'))
                & $novo (& $v 'name') "$lib\steamapps\common\$(& $v 'installdir')" ([double]('0' + (& $v 'SizeOnDisk'))) 'Jogo da Steam' $(if ($jogado) { [DateTimeOffset]::FromUnixTimeSeconds($jogado).LocalDateTime } else { $null })
            }
        }
    }
    foreach ($f in @(Get-ChildItem -LiteralPath "$env:ProgramData\Epic\EpicGamesLauncher\Data\Manifests" -Filter '*.item' -ErrorAction SilentlyContinue)) {
        try { $j = (& $ler $f.FullName) | ConvertFrom-Json; $pular.Add($j.InstallLocation.Replace('/', '\')); & $novo $j.DisplayName $j.InstallLocation.Replace('/', '\') ([double]$j.InstallSize) 'Jogo da Epic' $null } catch { }
    }

    $raiz = "$env:SystemDrive\"
    $fora = 'Windows', 'Users', 'Program Files', 'Program Files (x86)', 'ProgramData', 'System Volume Information', '$Recycle.Bin', 'Recovery', 'Config.Msi'
    $pastas = @(Get-ChildItem -LiteralPath $raiz -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $fora })
    $pastas += @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:LOCALAPPDATA, $env:APPDATA | ForEach-Object { Get-ChildItem -LiteralPath $_ -Directory -Force -ErrorAction SilentlyContinue })
    $pastas += @(Get-ChildItem -LiteralPath $env:USERPROFILE -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'AppData' })
    foreach ($p in $pastas) {
        if ($pular -contains $p.FullName -or $p.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { continue }
        & $novo $p.Name $p.FullName ([CentralDoPC.Limpador]::Medir($p.FullName, [datetime]::MaxValue, $pular.ToArray()).Bytes) 'Pasta' $null
    }
    $itens | Where-Object { $_.GB -ge $MinimoGB } | Sort-Object GB -Descending
}

function Format-Tamanho([double]$Bytes) {
    if ($Bytes -ge 1GB) { ($Bytes / 1GB).ToString('0.0') + ' GB' } elseif ($Bytes -ge 1MB) { ($Bytes / 1MB).ToString('0') + ' MB' } elseif ($Bytes -gt 0) { 'menos de 1 MB' } else { '0 MB' }
}
