#####################################################
# Uses Terraform OUTPUTS as input - no names or keys
# are typed by hand. Run after `terraform apply`.
#####################################################

$StorageAccount = terraform output -raw storage_account_name
$Container      = terraform output -raw container_name
$StorageKey     = terraform output -raw primary_access_key   # sensitive output
$ContainerUrl   = terraform output -raw container_url

Write-Host ""
Write-Host "Storage Account : $StorageAccount"
Write-Host "Container       : $Container"
Write-Host ""
Write-Host "Uploading file.txt..."

az storage blob upload `
    --account-name   $StorageAccount `
    --account-key    $StorageKey `
    --container-name $Container `
    --name           file.txt `
    --file           .\file.txt `
    --overwrite      true `
    --output         none

if ($LASTEXITCODE -eq 0) {
    Write-Host "Upload completed: $ContainerUrl/file.txt"
    Write-Host "(The container is private, so this URL needs a key or SAS to open.)"
} else {
    Write-Host "Upload failed."
}
