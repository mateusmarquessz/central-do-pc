param([string]$App, [string]$Pasta)
# Usa o instalador como uma pessoa, clicando nos botões, com a janela fora da tela. Tudo em pastas e chave de registro de mentira.
# O pedido de permissão do Windows não dá para clicar por aqui: /comoadmin faz o mesmo caminho (o ajudante) sem o pedido.
$ErrorActionPreference = 'Stop'
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
$exe = "$(Split-Path $App)\Instalar Central do PC.exe"; $dest = "$Pasta\Programas é\CentralDoPC"; $mesa = "$Pasta\mesa"; $menu = "$Pasta\menu"; $chave = 'Software\CentralDoPC_TesteJanela'
foreach ($d in $mesa, $menu, "$Pasta\temp") { [void][IO.Directory]::CreateDirectory($d) }
$env:TEMP = $env:TMP = "$Pasta\temp"
$semdest = { param($extra) $q = Start-Process $exe -PassThru -ArgumentList "/silencioso /log `"$Pasta\log.txt`" /mesa `"$mesa`" /menu `"$menu`" /chave $chave $extra"; [void]$q.Handle; [void]$q.WaitForExit(40000); $script:texto = [IO.File]::ReadAllText("$Pasta\log.txt"); $q.ExitCode }
function Esperar([scriptblock]$Ate) { $f = (Get-Date).AddSeconds(8); while ((Get-Date) -lt $f) { if (& $Ate) { return $true }; Start-Sleep -Milliseconds 80 }; $false }
try {
    Add-Type -Namespace W -Name U -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p,IntPtr a,string c,string t);[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);[DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h,uint m,IntPtr w,string l);'
    $zero = [IntPtr]::Zero; $nulo = [NullString]::Value
    # Acha pelo texto; se o texto for vazio, acha a caixa de escrever.
    function Achar([string]$t) {
        $ate = (Get-Date).AddSeconds(8)
        while ((Get-Date) -lt $ate) {
            $j = [W.U]::FindWindowEx($zero, $zero, $nulo, 'Instalador da Central do PC')
            if ($j -ne $zero) { $h = $zero; while (($h = [W.U]::FindWindowEx($j, $h, $nulo, $nulo)) -ne $zero) { $x = $zero; while (($x = [W.U]::FindWindowEx($h, $x, $nulo, $(if ($t) { $t } else { $nulo }))) -ne $zero) { if (-not [W.U]::IsWindowVisible($x)) { continue }; if ($t) { return $x }; $n = New-Object Text.StringBuilder 100; [void][W.C]::GetClassName($x, $n, 100); if ($n.ToString() -like '*EDIT*') { return $x } } } }
            Start-Sleep -Milliseconds 60
        }
        $zero
    }
    Add-Type -Namespace W -Name C -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h,System.Text.StringBuilder s,int n);[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h,uint m,int w,System.Text.StringBuilder l);'
    function Clicar([string]$t) { $b = Achar $t; if ($b -eq $zero) { "     não achei: $t" | Out-Host; return }; [void](Esperar { [W.U]::IsWindowEnabled($b) }); [void][W.U]::PostMessage($b, 0xF5, $zero, $zero); Start-Sleep -Milliseconds 150 }
    $outra = "$Pasta\Jogos e apps\Minha Central"; $com = "/fora /mesa `"$mesa`" /menu `"$menu`" /chave $chave"
    '1) instalar numa pasta comum, sem administrador'
    $p = Start-Process $exe -PassThru -ArgumentList "$com /destino `"$dest`""
    Clicar 'Avançar'
    Check 'este PC tem tudo o que o app precisa' (@('Windows 11 ou 10, de 64 bits', 'Windows PowerShell 5.1', '.NET Framework 4.7.2', 'Informações do sistema (WMI)', 'Windows Update', 'Ponto de restauração' | Where-Object { (Achar "$($_): Certo") -eq $zero }).Count -eq 0)
    Clicar 'Avançar'; $e = Achar ''
    [void][W.U]::SendMessage($e, 0xC, $zero, "$env:SystemRoot\X"); $b = Achar 'Avançar'
    Check 'pasta que não serve trava o Avançar' (-not [W.U]::IsWindowEnabled($b))
    [void][W.U]::SendMessage($e, 0xC, $zero, 'Programas\x'); Check 'caminho pela metade também' (-not [W.U]::IsWindowEnabled($b))
    [void][W.U]::SendMessage($e, 0xC, $zero, $outra); Check 'pasta boa libera' ([W.U]::IsWindowEnabled($b))
    Clicar 'Avançar'; Clicar 'Atalho na área de trabalho'; Clicar 'Avançar'
    Check 'resumo mostra a pasta e os atalhos' ((Achar $outra) -ne $zero -and (Achar 'Menu Iniciar') -ne $zero -and (Achar 'Só o seu usuário do Windows.') -ne $zero)
    Clicar 'Voltar'; Clicar 'Voltar'; $lido = New-Object Text.StringBuilder 400; [void][W.C]::SendMessage((Achar ''), 0xD, 400, $lido); Check 'Voltar mantém a pasta escolhida' ($lido.ToString() -eq $outra)
    Clicar 'Avançar'; Clicar 'Avançar'; Check 'nada foi copiado antes de Instalar' (-not (Test-Path $outra))
    Clicar 'Instalar'; Check 'concluiu' ((Achar 'Instalação concluída') -ne $zero)
    Clicar 'Abrir a Central do PC agora'; Clicar 'Concluir'; [void]$p.WaitForExit(6000)
    Check 'instalou na pasta escolhida, só com o atalho escolhido' ($p.HasExited -and (Test-Path "$outra\CentralDoPC.ps1") -and (Test-Path "$menu\Central do PC.lnk") -and -not (Test-Path "$mesa\Central do PC.lnk") -and -not (Test-Path -LiteralPath $dest))
    Check 'da próxima vez, acha sozinho onde está' ((& $semdest '/semmesa') -eq 0 -and $script:texto -eq 'atualizada')
    $p = Start-Process "$outra\Desinstalar.exe" -PassThru -ArgumentList "/desinstalar $com"
    Clicar 'Desinstalar'; [void](Achar 'Desinstalada'); Clicar 'Concluir'; [void]$p.WaitForExit(6000)
    Check 'desinstalou clicando' ($p.HasExited -and -not (Test-Path $outra) -and -not (Test-Path "$menu\Central do PC.lnk") -and -not (Test-Path "HKCU:\$chave"))

    '2) para todos os usuários, pelo ajudante'
    $adm = "$Pasta\Arquivos\Central do PC"; $com = "$com /comoadmin"
    $p = Start-Process $exe -PassThru -ArgumentList "$com /destino `"$adm`""
    Clicar 'Avançar'; Clicar 'Avançar'; Clicar 'Avançar'; Clicar 'Avançar'
    Check 'resumo avisa que vai pedir permissão' ((Achar 'Todos os usuários deste PC. O Windows vai pedir a sua permissão.') -ne $zero)
    Clicar 'Instalar'; Check 'concluiu' ((Achar 'Instalação concluída') -ne $zero)
    Clicar 'Abrir a Central do PC agora'; Clicar 'Concluir'; [void]$p.WaitForExit(6000)
    $k = Get-ItemProperty "HKCU:\$chave"
    Check 'arquivos, atalhos e registro no lugar' ($p.HasExited -and (Test-Path "$adm\CentralDoPC.ps1") -and (Test-Path "$adm\Desinstalar.exe") -and (Test-Path "$menu\Central do PC.lnk") -and (Test-Path "$mesa\Central do PC.lnk") -and $k.InstallLocation -eq $adm)
    # App aberto: o erro acontece no ajudante e tem de aparecer na janela.
    $falso = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -Command `"Start-Sleep 60; '$adm\CentralDoPC.ps1'`""
    $p = Start-Process $exe -PassThru -ArgumentList $com
    Clicar 'Avançar'; Clicar 'Avançar'; Clicar 'Avançar'; Clicar 'Instalar'
    Check 'erro do ajudante aparece na janela' ((Achar 'Não deu certo') -ne $zero -and (Achar 'A Central do PC está aberta. Feche o app e tente de novo.') -ne $zero)
    $falso.Kill(); [void]$falso.WaitForExit(3000)
    Clicar 'Tentar de novo'; Clicar 'Instalar'; Check 'tentar de novo funciona' ((Achar 'Instalação concluída') -ne $zero)
    Clicar 'Abrir a Central do PC agora'; Clicar 'Concluir'; [void]$p.WaitForExit(6000)

    '3) desinstalar de outro disco (uma cópia nos temporários faz o serviço)'
    $p = Start-Process "$adm\Desinstalar.exe" -PassThru -ArgumentList "/desinstalar /peloTemp $com"
    Clicar 'Desinstalar'; Check 'concluiu' ((Achar 'Desinstalada') -ne $zero); Clicar 'Concluir'
    Check 'não sobrou nada' ((Esperar { -not (Test-Path $adm) }) -and -not (Get-ChildItem $mesa, $menu) -and -not (Test-Path "HKCU:\$chave"))
    [void]$p.WaitForExit(3000)

    '4) requisitos que faltam (de mentira: nenhum serviço do Windows é tocado)'
    $antes = (Get-Service Winmgmt, wuauserv | ForEach-Object { "$($_.StartType)" }) -join ','
    $p = Start-Process $exe -PassThru -ArgumentList "$com /destino `"$adm`" /falta wmi,update"
    Clicar 'Avançar'; $b = Achar 'Corrigir'
    Check 'obrigatório desligado: só dá para Corrigir' ($b -ne $zero -and (Achar 'Informações do sistema (WMI): Desligado') -ne $zero -and (Achar 'Windows Update: Desligado') -ne $zero)
    Clicar 'Corrigir'; Check 'Corrigir resolve e libera' ((Achar 'Informações do sistema (WMI): Certo') -ne $zero -and (Achar 'Tudo certo. Pode avançar.') -ne $zero -and [W.U]::IsWindowEnabled((Achar 'Avançar')))
    $p.Kill(); [void]$p.WaitForExit(3000)
    $p = Start-Process $exe -PassThru -ArgumentList "$com /destino `"$adm`" /falta update"
    Clicar 'Avançar'; Clicar 'Pular'; Check 'opcional desligado: dá para pular' ((Achar 'Instalar em:') -ne $zero)
    $p.Kill(); [void]$p.WaitForExit(3000)
    $p = Start-Process $exe -PassThru -ArgumentList "$com /destino `"$adm`" /falta windows,powershell"
    Clicar 'Avançar'; $aviso = Achar 'Falta algo que o instalador não consegue resolver.'
    Check 'PC que não serve: não avança' ($aviso -ne $zero -and -not [W.U]::IsWindowEnabled((Achar 'Avançar')) -and (Achar 'Windows PowerShell 5.1: Faltando') -ne $zero)
    $p.Kill(); [void]$p.WaitForExit(3000)
    Check 'os serviços do Windows ficaram como estavam' ($antes -eq ((Get-Service Winmgmt, wuauserv | ForEach-Object { "$($_.StartType)" }) -join ','))
}
finally {
    foreach ($x in $p, $falso) { if ($x -and -not $x.HasExited) { $x.Kill() } }
    Get-Process CentralDoPC_removido_* -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$Pasta\*" } | Stop-Process -Force
    Remove-Item "HKCU:\$chave" -Recurse -Force -ErrorAction SilentlyContinue
}
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
