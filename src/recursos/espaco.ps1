# O que ocupa espaço: jogos, pastas e arquivos grandes. Só olha, não apaga nada.

# Percorre os discos uma vez, em quatro partes ao mesmo tempo, e guarda o total de cada pasta e os arquivos grandes. Entra no mesmo pacote de limpeza.ps1.
$script:CodigoLimpador += @'

namespace CentralDoPC {
public sealed class ArquivoGrande { public string Caminho; public long Bytes; public DateTime Data; public int Lugares = 1; }
public sealed class Varredura {
    [StructLayout(LayoutKind.Sequential, Pack = 4)] struct Ficha { public uint Atributos; public long Criado, Usado, Mudado; public uint Volume, TamAlto, TamBaixo, Nomes, IdAlto, IdBaixo; }
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern Microsoft.Win32.SafeHandles.SafeFileHandle CreateFile(string nome, uint acesso, uint partilha, IntPtr s, uint modo, uint f, IntPtr t);
    [DllImport("kernel32.dll")] static extern bool GetFileInformationByHandle(Microsoft.Win32.SafeHandles.SafeFileHandle h, out Ficha f);
    public readonly Dictionary<string, long> Pastas = new Dictionary<string, long>(StringComparer.OrdinalIgnoreCase);
    public readonly List<ArquivoGrande> Arquivos = new List<ArquivoGrande>();
    public long MinimoPasta = 50L << 20, MinimoArquivo = 100L << 20; public int SemAcesso;
    readonly HashSet<string> pular = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

    public void Rodar(string[] raizes, string[] fora) {
        foreach (var p in fora) pular.Add(p.TrimEnd('\\'));
        var partes = new List<string>(); foreach (var r in raizes) Abrir(new DirectoryInfo(r), 3, partes);
        System.Threading.Tasks.Parallel.ForEach(System.Collections.Concurrent.Partitioner.Create(partes, System.Collections.Concurrent.EnumerablePartitionerOptions.NoBuffering),
            new System.Threading.Tasks.ParallelOptions { MaxDegreeOfParallelism = 4 }, p => Subir(p, Somar(new DirectoryInfo(p), false)));
        var pequenas = new List<string>(); foreach (var x in Pastas) if (x.Value < MinimoPasta) pequenas.Add(x.Key);
        foreach (var x in pequenas) Pastas.Remove(x);
        Arquivos.Sort((a, b) => b.Bytes.CompareTo(a.Bytes)); JuntarRepetidos();
    }
    FileSystemInfo[] Itens(DirectoryInfo d) { try { return d.GetFileSystemInfos(); } catch { System.Threading.Interlocked.Increment(ref SemAcesso); return new FileSystemInfo[0]; } }
    bool Fora(DirectoryInfo d) { try { return (d.Attributes & FileAttributes.ReparsePoint) != 0 || pular.Contains(d.FullName.TrimEnd('\\')); } catch { return true; } }
    // Os primeiros níveis são abertos antes, para dividir o trabalho em partes parecidas.
    void Abrir(DirectoryInfo d, int nivel, List<string> partes) {
        lock (Pastas) if (!Pastas.ContainsKey(d.FullName)) Pastas[d.FullName] = 0; long t = 0;
        foreach (var i in Itens(d)) { var s = i as DirectoryInfo; if (s == null) t += Contar((FileInfo)i); else if (!Fora(s)) { if (nivel > 1) Abrir(s, nivel - 1, partes); else partes.Add(s.FullName); } }
        Subir(d.FullName, t);
    }
    // Soma na pasta e em todas as que estão acima dela.
    void Subir(string p, long t) { lock (Pastas) { long v; Pastas.TryGetValue(p, out v); Pastas[p] = v + t; while ((p = Path.GetDirectoryName(p)) != null && Pastas.TryGetValue(p, out v)) Pastas[p] = v + t; } }
    long Somar(DirectoryInfo d, bool guardar) {
        long t = 0;
        foreach (var i in Itens(d)) { var s = i as DirectoryInfo; if (s == null) t += Contar((FileInfo)i); else if (!Fora(s)) t += Somar(s, true); }
        if (guardar && t >= MinimoPasta) lock (Pastas) Pastas[d.FullName] = t;
        return t;
    }
    long Contar(FileInfo f) {
        try {
            if (((int)f.Attributes & (0x400 | 0x1000 | 0x40000 | 0x400000)) != 0) return 0;   // atalhos e arquivos que estão só na nuvem
            long n = f.Length; if (n >= MinimoArquivo) lock (Arquivos) Arquivos.Add(new ArquivoGrande { Caminho = f.FullName, Bytes = n, Data = f.LastWriteTime });
            return n;
        } catch { return 0; }
    }
    // Um arquivo pode aparecer em várias pastas e ocupar o disco uma vez só (gerenciadores de mods fazem isso).
    void JuntarRepetidos() {
        var vistos = new HashSet<string>();
        for (int i = 0; i < Arquivos.Count; i++) {
            using (var h = CreateFile(@"\\?\" + Arquivos[i].Caminho, 0, 7, IntPtr.Zero, 3, 0x02000000, IntPtr.Zero)) {
                Ficha f; if (h.IsInvalid || !GetFileInformationByHandle(h, out f) || f.Nomes < 2) continue;
                Arquivos[i].Lugares = (int)f.Nomes;
                if (!vistos.Add(f.Volume + ":" + f.IdAlto + ":" + f.IdBaixo)) Arquivos.RemoveAt(i--);
            }
        }
    }
    public KeyValuePair<string, long>[] Filhas(string pasta) {
        var l = new List<KeyValuePair<string, long>>(); foreach (var x in Pastas) if (string.Equals(Path.GetDirectoryName(x.Key), pasta, StringComparison.OrdinalIgnoreCase)) l.Add(x);
        l.Sort((a, b) => b.Value.CompareTo(a.Value)); return l.ToArray();
    }
}
}
'@

# Devolve a lista principal (jogos e pastas) e, por último, a varredura inteira, usada para entrar nas pastas e listar os arquivos.
$script:BlocoEspaco = {
    param([double]$MinimoGB, [string[]]$Raizes, [string]$Codigo)
    if ($Codigo -and -not ('CentralDoPC.Varredura' -as [type])) { Add-Type -TypeDefinition $Codigo }   # aqui, no segundo plano, para a janela não travar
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

    $discos = if ($Raizes) { $Raizes } else { @([System.IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.Name }) }
    foreach ($d in $discos) { foreach ($n in 'System Volume Information', '$Recycle.Bin', 'Recovery', 'Config.Msi') { $pular.Add((Join-Path $d $n)) } }
    $pular.Add($env:SystemRoot)
    $varredura = New-Object CentralDoPC.Varredura
    $varredura.MinimoPasta = [long][math]::Min($varredura.MinimoPasta, $MinimoGB * 1GB)
    $varredura.Rodar([string[]]@($discos), $pular.ToArray())

    # Nestas pastas interessa o que há dentro; elas mesmas não entram na lista.
    $abertas = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:LOCALAPPDATA, $env:APPDATA, $env:USERPROFILE) + $discos
    $fora = @($abertas) + @("$env:SystemDrive\Users", "$env:USERPROFILE\AppData")
    foreach ($a in $abertas | Where-Object { $_ } | Sort-Object -Unique) {
        foreach ($f in $varredura.Filhas($a)) { if ($fora -notcontains $f.Key -and $f.Value -ge $MinimoGB * 1GB) { & $novo (Split-Path $f.Key -Leaf) $f.Key $f.Value 'Pasta' $null } }
    }
    $itens | Where-Object { $_.GB -ge $MinimoGB } | Sort-Object GB -Descending
    [pscustomobject]@{ Varredura = $varredura }
}

# O que há dentro de uma pasta já medida. A última linha junta o que é pequeno demais para aparecer, para a soma fechar.
function Get-ConteudoEspaco($Varredura, [string]$Pasta) {
    $novo = { param($nome, $caminho, $bytes, $tipo, $data) [pscustomobject]@{ Nome = $nome; Pasta = $caminho; GB = $bytes / 1GB; Tipo = $tipo; Uso = $data } }
    $l = @(foreach ($f in $Varredura.Filhas($Pasta)) { & $novo (Split-Path $f.Key -Leaf) $f.Key $f.Value 'Pasta' $null })
    $l += @(foreach ($a in $Varredura.Arquivos) { if ([System.IO.Path]::GetDirectoryName($a.Caminho) -eq $Pasta) { & $novo ([System.IO.Path]::GetFileName($a.Caminho)) $a.Caminho $a.Bytes 'Arquivo' $a.Data } })
    $l | Sort-Object GB -Descending
    $resto = $Varredura.Pastas[$Pasta] / 1GB - [double]($l | Measure-Object GB -Sum).Sum
    if ($resto -gt 0.05) { & $novo 'Arquivos e pastas menores' $Pasta ($resto * 1GB) 'Somados' $null }
}

# Diz o que é o arquivo e se apagar é decisão sua. Na dúvida, trata como parte de um programa.
function Get-TipoArquivo([string]$Caminho) {
    $ext = [System.IO.Path]::GetExtension($Caminho).TrimStart('.').ToLower(); $nome = [System.IO.Path]::GetFileName($Caminho)
    if ($nome -in 'pagefile.sys', 'hiberfil.sys', 'swapfile.sys') { return @($(if ($nome -eq 'hiberfil.sys') { 'Hibernação' } else { 'Memória virtual' }), 'Do Windows', 'Atencao') }
    $tipo = switch -Regex ($ext) {
        '^(mp4|mkv|avi|mov|wmv|webm|m4v)$' { 'Vídeo'; break }
        '^(zip|rar|7z|gz|tar|xz)$' { 'Compactado'; break }
        '^(iso|img)$' { 'Imagem de disco'; break }
        '^(msi|msix|appx)$' { 'Instalador'; break }
        '^(vhd|vhdx|vmdk|vdi)$' { 'Máquina virtual'; break }
        '^(dmp|mdmp)$' { 'Relatório de erro'; break }
        '^exe$' { 'Programa'; break }
        default { if ($ext -and $ext.Length -le 8) { "Arquivo .$ext" } else { 'Arquivo' } }
    }
    $dentro = { param($p) $p -and $Caminho.StartsWith("$p\", [StringComparison]::OrdinalIgnoreCase) }
    $programa = (& $dentro "$env:USERPROFILE\AppData") -or (& $dentro $env:ProgramFiles) -or (& $dentro ${env:ProgramFiles(x86)}) -or (& $dentro $env:ProgramData)
    # Pasta de programa sem instalador (jogo descompactado, por exemplo) também fica nas suas pastas: arquivo desse tipo não é decisão rápida.
    $peca = $ext -in 'dll', 'sys', 'dat', 'pak', 'bin', '' -or ($ext -eq 'exe' -and -not (& $dentro "$env:USERPROFILE\Downloads"))
    if (-not $programa -and (($tipo -in 'Vídeo', 'Compactado', 'Imagem de disco', 'Instalador') -or ((& $dentro $env:USERPROFILE) -and -not $peca))) { @($tipo, 'Você decide', 'EmDia') } else { @($tipo, 'De um programa', 'NaoVerificado') }
}
