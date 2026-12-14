# Persist public release progress so interrupted publishing can resume safely.
function New-ReleaseProgress {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $Commit, [Parameter(Mandatory)][System.Collections.IDictionary] $Checksums)
    # State records public artifact identities and completed steps only, never credentials.
    return [pscustomobject]@{
        SchemaVersion = 1
        Version = $Release.Version
        Tag = $Release.Tag
        Title = $Release.Title
        Notes = $Release.Notes
        Commit = $Commit
        PackageChecksums = $Checksums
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
    param([Parameter(Mandatory)][psobject] $State, [Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $Commit, [Parameter(Mandatory)][System.Collections.IDictionary] $Checksums)
    if ($State.SchemaVersion -ne 1 -or $State.Version -ne $Release.Version -or $State.Tag -ne $Release.Tag) { throw 'Saved release state does not match the current release version.' }
    if ($State.Commit -ne $Commit) { throw "Saved release state is for commit $($State.Commit), while the current release commit is $Commit." }
    foreach ($package in $Release.Packages) {
        $name = $package.name
        $checksumProperty = $State.PackageChecksums.PSObject.Properties[$name]
        $recordedChecksum = if ($checksumProperty) { $checksumProperty.Value } else { $null }
        if (-not $recordedChecksum -or $recordedChecksum -ne $Checksums[$name]) {
            throw "The packaged archive for '$name' differs from the saved release state. Refusing to resume with changed artifacts."
        }
    }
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
