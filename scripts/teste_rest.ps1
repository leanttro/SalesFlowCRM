function Chamar($titulo, $desconto) {
    Write-Host "`n=== $titulo ===" -ForegroundColor Cyan
    $corpo = @{
        leadId = $script:lead
        descontoPercentual = $desconto
        enviar = $true
        criadoPorIA = $false
        resumoIA = "Teste pelo terminal"
        itens = @(
            @{ codigo = "CAN-001"; quantidade = 500 },
            @{ codigo = "ECO-001"; quantidade = 200 }
        )
    } | ConvertTo-Json -Depth 5
    $arq = Join-Path $env:TEMP "orcamento_teste.json"
    [IO.File]::WriteAllText($arq, $corpo)
    sf api request rest "/services/apexrest/orcamentos" --method POST --body "@$arq" --target-org SalesFlow
}
$r = sf data query --query "SELECT Id FROM Lead LIMIT 1" --target-org SalesFlow --json | ConvertFrom-Json
$script:lead = $r.result.records[0].Id
Chamar "15% (deve ficar Aguardando aprovacao)" 15
Chamar "5% (deve ser Aprovado sozinho)" 5
Chamar "25% (deve ser bloqueado, erro 400)" 25
Write-Host "`nFIM. Mande o print." -ForegroundColor Green
