# Persist public release progress so interrupted publishing can resume safely.
function New-ReleaseProgress {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $Commit)
    # State records public artifact identities and completed steps only, never credentials.
    return [pscustomobject]@{
        SchemaVersion = 2
        Version = $Release.Version
        Tag = $Release.Tag
        Title = $Release.Title
        Notes = $Release.Notes
        Commit = $Commit
        PackageChecksums = [pscustomobject]@{}
        PublishedPackages = @()
        CliVerified = $false
        TagPushed = $false
        GithubReleaseCreated = $false
        UpdatedUtc = [DateTime]::UtcNow.ToString('o')
    }
}

function Update-ReleaseProgress {
    param([Parameter(Mandatory)][psobject] $State)
    $State.UpdatedUtc = [DateTime]::UtcNow.ToString('o')
    Save-ReleaseState -State $State
}

function Assert-ReleaseProgress {
    param([Parameter(Mandatory)][psobject] $State, [Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $Commit)
    if ($State.SchemaVersion -ne 2) { throw 'Saved release progress uses an older format. A fresh publish can archive it after verifying no package versions were uploaded.' }
    if ($State.Version -ne $Release.Version -or $State.Tag -ne $Release.Tag) { throw 'Saved release state does not match the current release version.' }
    if ($State.Commit -ne $Commit) { throw "Saved release state is for commit $($State.Commit), while the current release commit is $Commit." }
    $packageNames = @($Release.Packages | ForEach-Object name)
    foreach ($property in $State.PackageChecksums.PSObject.Properties) {
        if ($property.Name -notin $packageNames -or $property.Value -notmatch '\A[0-9a-f]{64}\z') {
            throw "Saved release state has an invalid package checksum for '$($property.Name)'."
        }
    }
    foreach ($packageName in @($State.PublishedPackages)) {
        if ($packageName -notin $packageNames -or -not $State.PackageChecksums.PSObject.Properties[$packageName]) {
            throw "Saved release state records '$packageName' without a verified package checksum."
        }
    }
}

function Archive-ObsoleteReleaseProgress {
    param([Parameter(Mandatory)][string] $Version)
    $path = Get-ReleaseStatePath -Version $Version
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return }
    $state = Read-ReleaseState -Version $Version
    if ($state.SchemaVersion -ne 1 -or @($state.PublishedPackages).Count -gt 0) {
        throw "Release progress already exists for $Version. Resume it or inspect the saved state before starting a new release."
    }
    $suffix = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffZ')
    $archivePath = "$path.schema$($state.SchemaVersion)-$suffix"
    Move-Item -LiteralPath $path -Destination $archivePath
    Write-ReleaseStatus -Message "Archived obsolete empty release checkpoint as $(Split-Path -Leaf $archivePath)." -Kind INFO
}

function Test-PackageIsRecorded {
    param([Parameter(Mandatory)][psobject] $State, [Parameter(Mandatory)][string] $PackageName)
    return @($State.PublishedPackages) -contains $PackageName
}

function Add-PublishedPackage {
    param([Parameter(Mandatory)][psobject] $State, [Parameter(Mandatory)][string] $PackageName)
    if (-not (Test-PackageIsRecorded -State $State -PackageName $PackageName)) {
        $State.PublishedPackages = @($State.PublishedPackages) + $PackageName
        Update-ReleaseProgress -State $State
    }
}
