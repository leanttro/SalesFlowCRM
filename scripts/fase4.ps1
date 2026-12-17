function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$env:PYTHONUTF8 = "1"

# .env e pastas locais nunca vao para o Git
foreach ($linha in @(".env", ".venv/", ".chroma/", "__pycache__/")) {
    if (-not (Select-String -Path .gitignore -Pattern $linha -SimpleMatch -Quiet)) { Add-Content .gitignore "`r`n$linha" }
}

if (-not (Test-Path .venv)) {
    $criado = $false
    if (Get-Command py -ErrorAction SilentlyContinue) {
        foreach ($v in @("-3.12", "-3.13", "-3.11", "-3.10")) {
            py $v --version 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { py $v -m venv .venv; $criado = $true; break }
        }
    }
    if (-not $criado) { python -m venv .venv }
    Conferir "criar ambiente Python (precisa do Python 3.10 a 3.13)"
}
$py = ".\.venv\Scripts\python.exe"
& $py --version
& $py -m pip install -q -r requirements.txt
Conferir "instalar bibliotecas"

if (-not (Test-Path .env)) { Copy-Item .env.example .env }
if (-not (Select-String -Path .env -Pattern "^GROQ_API_KEY=\S+" -Quiet)) {
    Write-Host "Cole sua chave da Groq depois de GROQ_API_KEY=, salve e feche o Bloco de Notas." -ForegroundColor Yellow
    Start-Process notepad .env -Wait
}

Write-Host "Indexando (na primeira vez baixa o modelo, pode demorar)..."
& $py agent/rag.py indexar
Conferir "indexar"
& $py -m pytest tests -q
Conferir "testes"
foreach ($p in @("Posso dar 15% de desconto?", "Qual a quantidade minima de canetas?", "Voces fazem entrega por drone?")) {
    & $py agent/rag.py $p
    Conferir "pergunta"
}
Write-Host "`nFASE 4 OK" -ForegroundColor Green
