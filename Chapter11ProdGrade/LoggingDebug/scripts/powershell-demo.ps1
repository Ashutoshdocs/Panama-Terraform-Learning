# Run from the project root:
# Set-ExecutionPolicy -Scope Process Bypass
# .\scripts\powershell-demo.ps1

$ErrorActionPreference = "Stop"
Push-Location (Join-Path $PSScriptRoot "..\terraform")

try {
    Write-Host "== Azure identity =="
    az account show --output table

    Write-Host "== Initialize and validate =="
    terraform init
    terraform fmt -check
    terraform validate

    Write-Host "== Normal plan =="
    terraform plan

    Write-Host "== TRACE logs to file =="
    Remove-Item .\terraform-trace.log -ErrorAction SilentlyContinue
    $env:TF_LOG = "TRACE"
    $env:TF_LOG_PATH = ".\terraform-trace.log"
    terraform plan
    Remove-Item Env:TF_LOG
    Remove-Item Env:TF_LOG_PATH

    Write-Host "== Core-only logs =="
    Remove-Item .\terraform-core.log -ErrorAction SilentlyContinue
    $env:TF_LOG_CORE = "TRACE"
    $env:TF_LOG_PATH = ".\terraform-core.log"
    terraform plan
    Remove-Item Env:TF_LOG_CORE
    Remove-Item Env:TF_LOG_PATH

    Write-Host "== Provider-only logs =="
    Remove-Item .\terraform-provider.log -ErrorAction SilentlyContinue
    $env:TF_LOG_PROVIDER = "TRACE"
    $env:TF_LOG_PATH = ".\terraform-provider.log"
    terraform plan
    Remove-Item Env:TF_LOG_PROVIDER
    Remove-Item Env:TF_LOG_PATH

    Write-Host "Demo complete. Apply manually with: terraform apply"
}
finally {
    Remove-Item Env:TF_LOG -ErrorAction SilentlyContinue
    Remove-Item Env:TF_LOG_CORE -ErrorAction SilentlyContinue
    Remove-Item Env:TF_LOG_PROVIDER -ErrorAction SilentlyContinue
    Remove-Item Env:TF_LOG_PATH -ErrorAction SilentlyContinue
    Pop-Location
}
