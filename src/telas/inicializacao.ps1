# Tela Inicialização.

# Relê o estado de cada programa, que pode ter acabado de mudar. Um pouco por vez: devolve $true enquanto faltar algum.
function Read-Inicio {
    $todos = @($script:Analise.Inicio); $tempo = [System.Diagnostics.Stopwatch]::StartNew()
    while ($script:InicioLidos -lt $todos.Count) {
        if ($tempo.ElapsedMilliseconds -gt 25) { return $true }
        $p = $todos[$script:InicioLidos++]
        $acao = Resolve-Acao $p.Chave
        $e = Get-EstadoAcao $acao
        $p.Ativo = if ($acao.Tipo -eq 'Binary') { Test-InicioAtivo $e } else { $e.Valor -in 2, 4 }
    }
    $script:InicioLidos = 0
}

function Update-GradeInicio {
    $g = $script:UI.GradeInicio; $a = $script:Analise
    $g.Comecar()
    try {
        $g.MaximoBarra = [math]::Max(1, ($a.Inicio | Measure-Object MB -Maximum).Maximum)
        foreach ($p in $a.Inicio) {
            $sit = if ($p.Protegido) { 'Necessário' } elseif ($p.Ativo) { 'Abre sozinho' } else { 'Desativado' }
            $nivel = if ($p.Protegido) { 'NaoVerificado' } elseif (-not $p.Ativo) { 'EmDia' } elseif ($p.MB -ge 200) { 'Desatualizado' } elseif ($p.MB -ge 50) { 'Atencao' } else { 'NaoVerificado' }
            Add-Linha $g @($false, "$($p.Nome)`n$($p.Origem)", $(if ($p.MB) { $p.MB } else { $null }), $sit, $p.Nota) $p $nivel (-not $p.Protegido)
        }
    }
    finally { $g.Terminar() }
}

function Invoke-MudarInicio([bool]$Ativar) {
    $itens = @(Get-Marcadas $script:UI.GradeInicio | Where-Object { $_.Ativo -ne $Ativar })
    $verbo = if ($Ativar) { 'Reativar' } else { 'Desativar' }
    if (-not $itens) { [void](Show-Mensagem "Marque pelo menos um programa $(if ($Ativar) { 'desativado' } else { 'ativado' })."); return }
    $txt = "$verbo na inicialização do Windows?`n`n" + (($itens | ForEach-Object { "• $($_.Nome)$(if (-not $Ativar) { ": $($_.Nota)" })" }) -join "`n") + "`n`nNada é desinstalado. Vale a partir da próxima vez que o PC ligar."
    if ((Show-Mensagem $txt 'Question' 'YesNo') -ne 'Yes') { return }
    $ops = @(foreach ($i in $itens) {
        $a = Resolve-Acao $i.Chave
        $destino = Get-EstadoDesejado $a
        if ($Ativar) { $destino.Valor = if ($a.Tipo -eq 'Binary') { '020000000000000000000000' } else { 2 } }
        New-Operacao $i.Chave "Inicialização: $($i.Nome)" $destino
    })
    Start-Operacoes $ops 'aplicar'
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaInicializacao {
    $ui.GradeInicio = & $novaGrade @(
        @{ N = 'Nome'; T = 'Programa'; P = 28; K = 'dupla' }; @{ N = 'MB'; T = 'Memória agora'; P = 18; K = 'barra' }; @{ N = 'Sit'; T = 'Situação'; P = 14; K = 'pilula' }
        @{ N = 'Nota'; T = 'Se você desativar'; P = 46 }) 'Marcar'
    $bOff = New-Botao 'Desativar marcados...' { Invoke-Seguro { Invoke-MudarInicio $false } } -Principal
    $bOn = New-Botao 'Reativar marcados...' { Invoke-Seguro { Invoke-MudarInicio $true } }
    $ui.GradeInicio.Vazio = 'Analisando o PC...'; $ui.GradeInicio.SemNada = 'Nenhum programa abre junto com o Windows.'
    $ui.AbaInicio = & $novaAba 'Inicialização' ('Programas que abrem junto com o Windows. Desativar aqui é igual a fazer pelo Gerenciador de Tarefas: nada é desinstalado, ele só deixa de abrir sozinho. ' +
        'Em branco na memória = não está aberto agora ou não deu para medir.') (& $emoldurar $ui.GradeInicio) @($bOff, $bOn)
}
