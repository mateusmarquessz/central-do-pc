param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Antes e depois: mede de verdade uma vez e confere com o Windows; o resto usa medições simuladas.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = ''; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
$script:msgs = @(); $script:resposta = 'Yes'
function Show-Mensagem([string]$Texto, [string]$Icone, [string]$Botoes) { $script:msgs += $Texto; $script:resposta }
function Start-Analise { }
$Autoteste = $Pasta; Initialize-App; $Autoteste = ''
function Esperar { $f = (Get-Date).AddSeconds(35); while ($script:Tarefas.Count -and (Get-Date) -lt $f) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 50 } }
$Autoteste = $Pasta; New-JanelaPrincipal; $Autoteste = ''   # janela fora da tela
$f = $script:UI.Form; $f.Show(); 1..5 | ForEach-Object { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 60 }
$aba = $script:UI.Abas.TabPages | Where-Object { $_.Text -eq 'Antes e depois' }; $script:UI.Abas.SelectedTab = $aba
function Foto($n) { [System.Windows.Forms.Application]::DoEvents(); $f.Refresh(); [System.Windows.Forms.Application]::DoEvents(); $b = [CentralDoPC.Tema]::Foto($f); $b.Save("$Pasta\$n.png"); $b.Dispose() }
function Cartao($k) { $script:UI.CartoesMedicao[$k] }
try {
    '1) vazio'
    Check 'explica o passo 1' ($script:UI.EstadoMedicao.Text -like 'Passo 1*' -and (Cartao 'Memoria').Detalhe -eq 'Ainda não medido')
    Foto 'vazio'
    Invoke-Medir
    Check 'sem análise não mede' ($script:msgs[-1] -like 'Espere a análise*' -and $script:Tarefas.Count -eq 0)

    '2) medição real, conferida com o Windows'
    $script:Analise = [pscustomobject]@{ Inicio = @([pscustomobject]@{ Ativo = $true }, [pscustomobject]@{ Ativo = $true }, [pscustomobject]@{ Ativo = $false }) }
    $real = Get-Ligada; $min = ((Get-Date) - $real.Quando).TotalMinutes
    $script:resposta = 'No'; Invoke-Medir
    if ($min -gt 15) { Check 'avisa que o PC está ligado há muito tempo, e Não cancela' ($script:msgs[-1] -like '*ligado há*reinicie*' -and $script:Tarefas.Count -eq 0) } else { Esperar }
    $script:resposta = 'Yes'; Invoke-Medir; Esperar
    $m = $script:Medicoes.Itens[-1]
    $os = Get-CimInstance Win32_OperatingSystem; $uso = ($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB
    $boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime; $wl = (Get-Process winlogon | Select-Object -First 1)
    "     memória $($m.Memoria) GB (Windows $($uso.ToString('0.0'))), programas $($m.Programas): $($m.Nomes -join ', ')"
    "     processos $($m.Processos) (Windows $($os.NumberOfProcesses)), tela de entrada $($m.Entrada) s, processador $($m.Cpu)%, disco $($m.Disco) GB, ligado há $($m.LigadoMin) min, tipo $($real.Tipo)"
    Check 'memória confere (0,6 GB)' ([math]::Abs($m.Memoria - $uso) -le 0.6)
    Check 'processos conferem (até 20)' ([math]::Abs($m.Processos - $os.NumberOfProcesses) -le 20)
    Check 'disco confere' ([math]::Abs($m.Disco - (Get-Volume -DriveLetter $env:SystemDrive[0]).SizeRemaining / 1GB) -le 1)
    Check 'hora de ligar confere' ($real.Tipo -ne 0 -or [math]::Abs(($real.Quando - $boot).TotalSeconds) -le 5)
    Check 'tela de entrada plausível' ($real.Tipo -ne 0 -or ($m.Entrada -ge 3 -and $m.Entrada -le 120))
    Check 'conta só os ativos na inicialização' ($m.Inicio -eq 2)
    Check 'virou o Antes e pede o passo 2' ($script:Medicoes.Antes -eq $m.Id -and $script:UI.EstadoMedicao.Text -like 'Antes guardado*')
    Import-Medicoes
    Check 'ficou guardada em arquivo' ($script:Medicoes.Itens.Count -eq 1 -and $script:Medicoes.Itens[0].Memoria -eq $m.Memoria -and @($script:Medicoes.Itens[0].Nomes).Count -eq $m.Programas)

    '3) contas'
    $sim = { param($quando, $lig, $mem, $nomes, $ini, $ent, $cpu, $disco, $tipo = 0)
        New-Medicao ([pscustomobject]@{ MemoriaGB = $mem; Cpu = $cpu; Nomes = $nomes; Processos = 200; TelaEntrada = $quando.AddMinutes(-$lig).AddSeconds($ent); DiscoGB = $disco }) ([pscustomobject]@{ Quando = $quando.AddMinutes(-$lig); Tipo = $tipo }) $quando $ini }
    $h = [datetime]'2026-12-20T21:00:00'
    $a = & $sim $h 3 7.9 @('Discord', 'Steam', 'WhatsApp', 'Logitech G HUB') 11 24 6 342
    $d = & $sim $h.AddDays(1) 4 5.4 @('Logitech G HUB') 4 21 3 345.2
    $x = { param($k) $r = Get-Diferenca $k $a.$k $d.$k; "$($r.Texto)/$($r.Nivel)" }; $menos = [string][char]0x2212; $v = (Get-Culture).NumberFormat.NumberDecimalSeparator
    Check 'memória -2,5 GB melhorou' ((& $x 'Memoria') -eq "${menos}2${v}5 GB/EmDia")
    Check 'programas e inicialização' ((& $x 'Programas') -eq "${menos}3/EmDia" -and (& $x 'Inicio') -eq "${menos}7/EmDia")
    Check '3 segundos de diferença conta como igual' ((& $x 'Entrada') -eq 'Igual/NaoVerificado')
    Check 'mais espaço livre é bom' ((& $x 'Disco') -like '+3 GB/EmDia')
    $r = Get-Diferenca 'Memoria' 5.4 7.9; Check 'subir a memória é piora' ($r.Texto -eq "+2${v}5 GB" -and $r.Nivel -eq 'Atencao')
    $r = Get-Diferenca 'Entrada' $null 20; Check 'sem medida não inventa diferença' ($r.Texto -eq '' -and $null -eq $r.Valor)
    $fr = & $sim $h 3 7 @() 5 20 5 300 1; Check 'Inicialização rápida: não inventa tempo' ($null -eq $fr.Entrada -and $fr.LigadoMin -eq 3)
    Check 'momento bom: 2 a 15 min' ((@(1, 2, 15, 16 | ForEach-Object { Test-BoaMedicao $_ }) -join ',') -eq 'False,True,True,False')

    '4) tela com comparação justa'
    $script:Medicoes = @{ Itens = @(); Antes = ''; Depois = '' }; Add-Medicao $a; Add-Medicao $d; Update-Medicoes $d.Id
    Check 'conclusão' ($script:UI.EstadoMedicao.Text -like "A memória em uso caiu 2${v}5 GB.*justa*")
    Check 'cartões' ((Cartao 'Memoria').Situacao -eq "${menos}2${v}5 GB" -and (Cartao 'Memoria').Detalhe -eq "Antes: 7${v}9 GB" -and (Cartao 'Programas').Detalhe -like 'Antes: 4. Saiu: Discord, Steam*')
    Check 'mais nova em cima, com o papel' ((@($script:UI.GradeMedicoes.Rows | ForEach-Object { $_.Cells['Papel'].Value }) -join ',') -eq 'Depois,Antes')
    Foto 'justa'

    '5) comparação que engana'
    $torta = & $sim $h.AddDays(2) 380 10.8 @('Discord', 'Google Chrome', 'Steam') 4 21 9 344 1; Add-Medicao $torta; Update-Medicoes $torta.Id
    Check 'avisa que foram medidas em momentos diferentes' ($script:UI.EstadoMedicao.Text -like '*subiu*pode enganar*3 min*6 h*')
    Foto 'injusta'
    $f.Size = $f.MinimumSize; Foto 'mini'
    $menu = $script:UI.StatusTexto.Parent
    Check 'menu inteiro visível no tamanho mínimo' (@($menu.Controls | Where-Object { $_.Visible -and $_.Text -and ($_.Bottom -gt $menu.ClientSize.Height -or $_.Height -lt 20) }).Count -eq 0)
    $extra = & $sim $h.AddDays(3) 3 6 @('Logitech G HUB', 'Google Chrome') 4 21 9 344
    Check 'avisa programa aberto a mais' ((Get-Conclusao $a $extra)[0] -like '*não estavam no Antes: Google Chrome*')

    '6) escolher e excluir'
    Invoke-PapelMedicao 'Antes'   # a selecionada é o Depois: troca os lados
    Check 'troca Antes e Depois' ($script:Medicoes.Antes -eq $torta.Id -and $script:Medicoes.Depois -eq $a.Id)
    $script:resposta = 'No'; Invoke-ExcluirMedicao; Check 'Não mantém a medição' ($script:Medicoes.Itens.Count -eq 3)
    $script:resposta = 'Yes'; Invoke-ExcluirMedicao
    Check 'exclui e escolhe outra para o lugar' ($script:Medicoes.Itens.Count -eq 2 -and $script:Medicoes.Antes -eq $d.Id -and $script:Medicoes.Depois -eq $a.Id)
    Remove-Medicao $d.Id; Remove-Medicao $a.Id; Update-Medicoes
    Check 'excluir tudo volta ao passo 1' ($script:Medicoes.Antes -eq '' -and $script:Medicoes.Depois -eq '' -and $script:UI.EstadoMedicao.Text -like 'Passo 1*')
    Invoke-PapelMedicao 'Antes'; Check 'lista vazia só avisa' ($script:msgs[-1] -like 'Clique primeiro*')
    [IO.File]::WriteAllText($script:ArquivoMedicoes, '{quebrado'); Import-Medicoes; Check 'arquivo estragado não trava' ($script:Medicoes.Itens.Count -eq 0)
}
finally { $f.Close(); $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
