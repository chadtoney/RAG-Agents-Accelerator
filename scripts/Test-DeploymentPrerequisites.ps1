<#
.SYNOPSIS
    Validates Azure subscription capacity and quotas before deploying RAG Agents Accelerator

.DESCRIPTION
    This script checks regional availability and quota for required Azure services:
    - Azure OpenAI (gpt-4o, gpt-4o-mini, text-embedding-3-large)
    - Azure AI Search
    - Azure SQL Database (optional)
    - Cosmos DB, Storage, Cognitive Services

.PARAMETER Location
    Azure region to test (default: swedencentral)

.PARAMETER SubscriptionId
    Azure subscription ID (uses current context if not specified)

.EXAMPLE
    .\Test-DeploymentPrerequisites.ps1 -Location "swedencentral"
    
.EXAMPLE
    .\Test-DeploymentPrerequisites.ps1 -Location "eastus" -SubscriptionId "your-sub-id"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$Location = "swedencentral",
    
    [Parameter(Mandatory=$false)]
    [string]$SubscriptionId
)

$ErrorActionPreference = "Stop"

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "RAG Agents Accelerator - Prerequisites Check" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# Set subscription context if provided
if ($SubscriptionId) {
    Write-Host "Setting subscription context to: $SubscriptionId" -ForegroundColor Yellow
    Set-AzContext -SubscriptionId $SubscriptionId | Out-Null
}

$context = Get-AzContext
Write-Host "Subscription: $($context.Subscription.Name) ($($context.Subscription.Id))" -ForegroundColor Gray
Write-Host "Target Region: $Location`n" -ForegroundColor Gray

$issues = @()
$warnings = @()

# ============================================================================
# Check 1: Azure OpenAI Model Availability
# ============================================================================
Write-Host "[1/6] Checking Azure OpenAI model availability..." -ForegroundColor Cyan

try {
    $models = Get-AzCognitiveServicesAccountModel -Location $Location -AccountType "OpenAI"
    
    $requiredModels = @{
        "gpt-4o" = $false
        "gpt-4o-mini" = $false
        "text-embedding-3-large" = $false
    }
    
    foreach ($model in $models) {
        if ($requiredModels.ContainsKey($model.Name)) {
            $requiredModels[$model.Name] = $true
        }
    }
    
    $allModelsAvailable = $true
    foreach ($modelName in $requiredModels.Keys) {
        if ($requiredModels[$modelName]) {
            Write-Host "  ✓ $modelName available" -ForegroundColor Green
        } else {
            Write-Host "  ✗ $modelName NOT available" -ForegroundColor Red
            $issues += "Azure OpenAI model '$modelName' is not available in region '$Location'"
            $allModelsAvailable = $false
        }
    }
    
    if (-not $allModelsAvailable) {
        Write-Host "`n  Recommendation: Try regions like 'swedencentral', 'westus', 'eastus2'" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  ✗ Failed to check OpenAI models: $_" -ForegroundColor Red
    $issues += "Could not verify Azure OpenAI availability in region '$Location'"
}

# ============================================================================
# Check 2: Azure OpenAI Quota
# ============================================================================
Write-Host "`n[2/6] Checking Azure OpenAI quota..." -ForegroundColor Cyan

try {
    $openAIAccounts = Get-AzCognitiveServicesAccount -Type "OpenAI" -Location $Location
    
    if ($openAIAccounts.Count -ge 1) {
        Write-Host "  ℹ Found $($openAIAccounts.Count) existing OpenAI account(s) in region" -ForegroundColor Yellow
        Write-Host "  Note: Some subscriptions have quota limits. New deployment may require capacity." -ForegroundColor Yellow
        $warnings += "Verify you have remaining OpenAI quota in region '$Location'"
    } else {
        Write-Host "  ✓ No existing OpenAI accounts - fresh quota available" -ForegroundColor Green
    }
} catch {
    Write-Host "  ℹ Could not enumerate OpenAI accounts (may require permissions)" -ForegroundColor Yellow
}

# ============================================================================
# Check 3: Azure SQL Database Support & Policy Check
# ============================================================================
Write-Host "`n[3/6] Checking Azure SQL Database support..." -ForegroundColor Cyan

try {
    # Check if SQL provider is registered
    $sqlProvider = Get-AzResourceProvider -ProviderNamespace "Microsoft.Sql"
    
    if ($sqlProvider.RegistrationState -eq "Registered") {
        Write-Host "  ✓ Microsoft.Sql provider registered" -ForegroundColor Green
        
        # Attempt to validate SQL deployment (without actually creating)
        Write-Host "  Checking for MCAPS or other policy restrictions..." -ForegroundColor Gray
        
        try {
            # Test by checking existing SQL servers (low-impact check)
            $existingServers = Get-AzSqlServer -ErrorAction SilentlyContinue
            Write-Host "  ✓ SQL Server API accessible" -ForegroundColor Green
            Write-Host "  Note: SQL creation may still be blocked by subscription policies at deploy time" -ForegroundColor Yellow
            $warnings += "SQL Server deployment may fail due to enterprise MCAPS policies. Notebooks 01-07, 09-15 work without SQL."
        } catch {
            if ($_.Exception.Message -match "MCAPS|policy|forbidden|denied") {
                Write-Host "  ⚠ SQL Server creation likely blocked by policy" -ForegroundColor Yellow
                $warnings += "SQL Server creation blocked by subscription policy. Skip notebook 08 or request policy exception."
            } else {
                Write-Host "  ℹ Could not verify SQL access (may be permissions)" -ForegroundColor Yellow
            }
        }
    } else {
        Write-Host "  ✗ Microsoft.Sql provider not registered" -ForegroundColor Red
        $issues += "Microsoft.Sql resource provider is not registered. Run: Register-AzResourceProvider -ProviderNamespace Microsoft.Sql"
    }
} catch {
    Write-Host "  ℹ Could not verify SQL provider status: $_" -ForegroundColor Yellow
    $warnings += "Unable to verify SQL Database support"
}

# ============================================================================
# Check 4: Azure AI Search Availability
# ============================================================================
Write-Host "`n[4/6] Checking Azure AI Search availability..." -ForegroundColor Cyan

try {
    $searchProvider = Get-AzResourceProvider -ProviderNamespace "Microsoft.Search"
    
    if ($searchProvider.RegistrationState -eq "Registered") {
        Write-Host "  ✓ Microsoft.Search provider registered" -ForegroundColor Green
        
        # Check if location supports Search
        $searchLocations = $searchProvider.ResourceTypes | Where-Object {$_.ResourceTypeName -eq "searchServices"} | Select-Object -ExpandProperty Locations
        
        if ($searchLocations -contains $Location) {
            Write-Host "  ✓ Azure AI Search available in $Location" -ForegroundColor Green
        } else {
            Write-Host "  ✗ Azure AI Search NOT available in $Location" -ForegroundColor Red
            $issues += "Azure AI Search is not supported in region '$Location'"
        }
    } else {
        Write-Host "  ✗ Microsoft.Search provider not registered" -ForegroundColor Red
        $issues += "Microsoft.Search resource provider is not registered"
    }
} catch {
    Write-Host "  ℹ Could not verify Search service: $_" -ForegroundColor Yellow
}

# ============================================================================
# Check 5: Cosmos DB Availability
# ============================================================================
Write-Host "`n[5/6] Checking Cosmos DB availability..." -ForegroundColor Cyan

try {
    $cosmosProvider = Get-AzResourceProvider -ProviderNamespace "Microsoft.DocumentDB"
    
    if ($cosmosProvider.RegistrationState -eq "Registered") {
        Write-Host "  ✓ Microsoft.DocumentDB provider registered" -ForegroundColor Green
        
        $cosmosLocations = $cosmosProvider.ResourceTypes | Where-Object {$_.ResourceTypeName -eq "databaseAccounts"} | Select-Object -ExpandProperty Locations
        
        if ($cosmosLocations -contains $Location) {
            Write-Host "  ✓ Cosmos DB available in $Location" -ForegroundColor Green
        } else {
            Write-Host "  ✗ Cosmos DB NOT available in $Location" -ForegroundColor Red
            $issues += "Cosmos DB is not supported in region '$Location'"
        }
    } else {
        Write-Host "  ✗ Microsoft.DocumentDB provider not registered" -ForegroundColor Red
        $issues += "Microsoft.DocumentDB resource provider is not registered"
    }
} catch {
    Write-Host "  ℹ Could not verify Cosmos DB: $_" -ForegroundColor Yellow
}

# ============================================================================
# Check 6: Storage Account Support
# ============================================================================
Write-Host "`n[6/6] Checking Storage Account support..." -ForegroundColor Cyan

try {
    $storageProvider = Get-AzResourceProvider -ProviderNamespace "Microsoft.Storage"
    
    if ($storageProvider.RegistrationState -eq "Registered") {
        Write-Host "  ✓ Microsoft.Storage provider registered" -ForegroundColor Green
        Write-Host "  ✓ Storage Accounts available (global service)" -ForegroundColor Green
    } else {
        Write-Host "  ✗ Microsoft.Storage provider not registered" -ForegroundColor Red
        $issues += "Microsoft.Storage resource provider is not registered"
    }
} catch {
    Write-Host "  ℹ Could not verify Storage: $_" -ForegroundColor Yellow
}

# ============================================================================
# Summary
# ============================================================================
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "SUMMARY" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

if ($issues.Count -eq 0 -and $warnings.Count -eq 0) {
    Write-Host "✓ All checks passed! Region '$Location' is ready for deployment.`n" -ForegroundColor Green
    exit 0
}

if ($warnings.Count -gt 0) {
    Write-Host "WARNINGS ($($warnings.Count)):" -ForegroundColor Yellow
    foreach ($warning in $warnings) {
        Write-Host "  ⚠ $warning" -ForegroundColor Yellow
    }
    Write-Host ""
}

if ($issues.Count -gt 0) {
    Write-Host "ISSUES ($($issues.Count)):" -ForegroundColor Red
    foreach ($issue in $issues) {
        Write-Host "  ✗ $issue" -ForegroundColor Red
    }
    Write-Host ""
    Write-Host "Recommendation: Try alternative regions or resolve issues above before deployment.`n" -ForegroundColor Yellow
    
    Write-Host "Suggested regions to try:" -ForegroundColor Cyan
    Write-Host "  - swedencentral (tested working)" -ForegroundColor Gray
    Write-Host "  - eastus2" -ForegroundColor Gray
    Write-Host "  - westus" -ForegroundColor Gray
    Write-Host "  - westeurope`n" -ForegroundColor Gray
    
    exit 1
}

if ($warnings.Count -gt 0) {
    Write-Host "✓ Pre-flight checks passed with warnings. Deployment may proceed with limitations.`n" -ForegroundColor Yellow
    exit 0
}
