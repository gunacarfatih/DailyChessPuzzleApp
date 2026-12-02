
$ErrorActionPreference = "Stop"

# Resolve paths relative to this script.
$frontendRoot = Split-Path -Parent $PSScriptRoot

$catalogPath = Join-Path $frontendRoot `
    "lib/core/constants/country_catalog.dart"

$outputPath = Join-Path $frontendRoot `
    "lib/core/localization/country_names.dart"

# Supported application languages.
$languages = @("tr", "en", "de", "es", "fr")

# Pin CLDR version for reproducible generation.
$cldrVersion = "46.1.0"

$baseUrl = "https://cdn.jsdelivr.net/npm/cldr-localenames-full@$cldrVersion/main"

# Read country codes from the Flutter catalog.
if (-not (Test-Path $catalogPath)) {
    throw "Country catalog not found: $catalogPath"
}

$catalogContent = Get-Content `
    -Path $catalogPath `
    -Raw `
    -Encoding UTF8

$catalogMatch = [regex]::Match(
    $catalogContent,
    '(?s)_rawCodes\s*=\s*(.*?);'
)

if (-not $catalogMatch.Success) {
    throw "Could not read _rawCodes from country catalog."
}

$countryCodes = @(
    [regex]::Matches(
        $catalogMatch.Groups[1].Value,
        '\b[A-Z]{2}\b'
    ) | ForEach-Object {
        $_.Value
    }
)

$uniqueCodes = @(
    $countryCodes | Sort-Object -Unique
)

if ($countryCodes.Count -ne 249 -or
    $uniqueCodes.Count -ne 249) {
    throw "Expected exactly 249 unique country codes."
}

Write-Host "Country codes: $($countryCodes.Count)" `
    -ForegroundColor Green

# Escape values for single-quoted Dart strings.
function ConvertTo-DartString {
    param([string]$Value)

    return $Value.Replace('\', '\\').
        Replace("'", "\'").
        Replace('$', '\$').
        Replace("`r", '\r').
        Replace("`n", '\n')
}

$lines = New-Object 'System.Collections.Generic.List[string]'

$lines.Add('// GENERATED FILE - DO NOT EDIT MANUALLY.')
$lines.Add('// Source: Unicode CLDR ' + $cldrVersion)
$lines.Add('// https://cldr.unicode.org/')
$lines.Add('// https://www.unicode.org/license.txt')
$lines.Add('// Generator: tool/generate_country_names.ps1')
$lines.Add('')
$lines.Add("import '../constants/country_catalog.dart';")
$lines.Add('')
$lines.Add('class CountryNames {')
$lines.Add('  CountryNames._();')
$lines.Add('')
$lines.Add('  static const Map<String, Map<String, String>> _names = {')

$totalTranslations = 0

foreach ($language in $languages) {

    Write-Host "Downloading language: $language" `
        -ForegroundColor Cyan

    $url = "$baseUrl/$language/territories.json"

    $response = Invoke-WebRequest `
        -Uri $url `
        -UseBasicParsing

    $json = $response.Content | ConvertFrom-Json

    $territories = $json.main.
        PSObject.Properties[$language].Value.
        localeDisplayNames.territories

    if ($null -eq $territories) {
        throw "Territory data missing for $language"
    }

    $lines.Add("    '$language': {")

    foreach ($code in $countryCodes) {

        $property = $territories.PSObject.Properties[$code]

        if ($null -eq $property -or
            [string]::IsNullOrWhiteSpace($property.Value)) {
            throw "Missing translation: $language / $code"
        }

        $name = ConvertTo-DartString `
            -Value ([string]$property.Value)

        $lines.Add("      '$code': '$name',")

        $totalTranslations++
    }

    $lines.Add('    },')

    Write-Host "$language : 249 translations completed." `
        -ForegroundColor Green
}

$lines.Add('  };')
$lines.Add('')
$lines.Add('  static const List<String> supportedLanguages = [')
$lines.Add("    'tr', 'en', 'de', 'es', 'fr',")
$lines.Add('  ];')
$lines.Add('')
$lines.Add('  static String? nameOf(')
$lines.Add('    String? countryCode,')
$lines.Add('    String languageCode,')
$lines.Add('  ) {')
$lines.Add('    final code = CountryCatalog.normalize(countryCode);')
$lines.Add('    if (code == null) return null;')
$lines.Add('')
$lines.Add('    final language = languageCode.trim().toLowerCase();')
$lines.Add('')
$lines.Add("    return _names[language]?[code] ?? _names['en']?[code];")
$lines.Add('  }')
$lines.Add('}')

$expectedTranslations = 249 * $languages.Count

if ($totalTranslations -ne $expectedTranslations) {
    throw "Translation count mismatch."
}

$outputDirectory = Split-Path -Parent $outputPath

New-Item `
    -ItemType Directory `
    -Force `
    -Path $outputDirectory | Out-Null

# Write UTF-8 without BOM.
$utf8 = New-Object System.Text.UTF8Encoding($false)

[System.IO.File]::WriteAllLines(
    $outputPath,
    $lines.ToArray(),
    $utf8
)

Write-Host ""
Write-Host "Generation completed successfully." `
    -ForegroundColor Green

Write-Host "Countries: $($countryCodes.Count)"
Write-Host "Languages: $($languages.Count)"
Write-Host "Translations: $totalTranslations"
Write-Host "Output: $outputPath"
