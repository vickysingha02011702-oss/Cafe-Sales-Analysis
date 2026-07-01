param(
    [string]$Workspace = $PSScriptRoot
)

$ErrorActionPreference = "Stop"

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

function Write-Json {
    param([string]$Path, $Value)
    Write-Utf8NoBom -Path $Path -Content (($Value | ConvertTo-Json -Depth 100) + "`n")
}

function New-Id { ([guid]::NewGuid().ToString("N")).Substring(0, 20) }

$sourceCsv = Join-Path $Workspace "cleaned_cafe_sales.csv"
$dashboardCsv = Join-Path $Workspace "cafe_sales_powerbi.csv"
$projectName = "CafeSalesDashboard"
$projectRoot = Join-Path $Workspace $projectName
$reportRoot = Join-Path $projectRoot "$projectName.Report"
$modelRoot = Join-Path $projectRoot "$projectName.SemanticModel"

if (-not (Test-Path -LiteralPath $sourceCsv)) {
    throw "Missing source file: $sourceCsv"
}

# Prepare a Power BI-safe source. Invalid dates remain blank instead of becoming a false month.
$rows = Import-Csv -LiteralPath $sourceCsv
$powerBiRows = foreach ($row in $rows) {
    $parsedDate = $null
    $dateText = $row.'Transaction Date'
    if ($dateText -and $dateText -ne "0") {
        try {
            $parsedDate = [datetime]::ParseExact($dateText, "dd-MM-yyyy", [cultureinfo]::InvariantCulture)
        } catch {
            $parsedDate = $null
        }
    }

    [pscustomobject]@{
        'Transaction ID' = $row.'Transaction ID'
        'Item' = $row.Item
        'Quantity' = [int]$row.Quantity
        'Price Per Unit' = [decimal]$row.'Price Per Unit'
        'Total Spent' = [decimal]$row.'Total Spent'
        'Payment Method' = $row.'Payment Method'
        'Location' = $row.Location
        'Transaction Date' = if ($parsedDate) { $parsedDate.ToString("yyyy-MM-dd") } else { "" }
        'Month Start' = if ($parsedDate) { (Get-Date -Year $parsedDate.Year -Month $parsedDate.Month -Day 1).ToString("yyyy-MM-dd") } else { "" }
        'Year' = if ($parsedDate) { $parsedDate.Year } else { "" }
        'Month Number' = if ($parsedDate) { $parsedDate.Month } else { "" }
        'Month Name' = if ($parsedDate) { $parsedDate.ToString("MMM", [cultureinfo]::InvariantCulture) } else { "Unknown Date" }
        'Year Month' = if ($parsedDate) { $parsedDate.ToString("yyyy-MM") } else { "Unknown Date" }
        'Date Status' = if ($parsedDate) { "Known" } else { "Unknown" }
    }
}
$powerBiRows | Export-Csv -LiteralPath $dashboardCsv -NoTypeInformation -Encoding UTF8

if (Test-Path -LiteralPath $projectRoot) {
    Remove-Item -LiteralPath $projectRoot -Recurse -Force
}

$pageOverview = New-Id
$pageDetail = New-Id
$directories = @(
    $projectRoot,
    $reportRoot,
    (Join-Path $reportRoot "definition"),
    (Join-Path $reportRoot "definition\pages"),
    (Join-Path $reportRoot "definition\pages\$pageOverview\visuals"),
    (Join-Path $reportRoot "definition\pages\$pageDetail\visuals"),
    (Join-Path $reportRoot "StaticResources\SharedResources\BaseThemes"),
    $modelRoot,
    (Join-Path $modelRoot ".pbi"),
    (Join-Path $modelRoot "definition"),
    (Join-Path $modelRoot "definition\tables"),
    (Join-Path $modelRoot "definition\cultures")
)
foreach ($directory in $directories) { New-Item -ItemType Directory -Path $directory -Force | Out-Null }

$pbip = [ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json'
    version = '1.0'
    artifacts = @(@{ report = @{ path = "$projectName.Report" } })
    settings = @{ enableAutoRecovery = $true }
}
Write-Json (Join-Path $projectRoot "$projectName.pbip") $pbip
Write-Utf8NoBom (Join-Path $projectRoot ".gitignore") "**/.pbi/localSettings.json`n**/.pbi/cache.abf`n"

Write-Json (Join-Path $modelRoot "definition.pbism") ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/semanticModel/definitionProperties/1.0.0/schema.json'
    version = '4.2'
    settings = @{}
})
Write-Json (Join-Path $modelRoot ".platform") ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json'
    metadata = @{ type = 'SemanticModel'; displayName = 'Cafe Sales Dashboard' }
    config = @{ version = '2.0'; logicalId = [guid]::NewGuid().ToString() }
})
Write-Json (Join-Path $modelRoot ".pbi\editorSettings.json") ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/semanticModel/editorSettings/1.0.0/schema.json'
    autodetectRelationships = $true
    parallelQueryLoading = $true
    typeDetectionEnabled = $true
    relationshipImportEnabled = $true
})

$databaseTmdl = @"
database
	compatibilityLevel: 1600
"@
Write-Utf8NoBom (Join-Path $modelRoot "definition\database.tmdl") ($databaseTmdl + "`n")

$modelTmdl = @"
model Model
	culture: en-US
	defaultPowerBIDataSourceVersion: powerBI_V3
	sourceQueryCulture: en-US
	dataAccessOptions
		legacyRedirects
		returnErrorValuesAsNull

ref table 'Cafe Sales'

ref cultureInfo en-US
"@
Write-Utf8NoBom (Join-Path $modelRoot "definition\model.tmdl") ($modelTmdl + "`n")

$csvPathM = $dashboardCsv.Replace('"', '""')
$tableTmdl = @"
table 'Cafe Sales'
	lineageTag: $([guid]::NewGuid())

	measure 'Total Revenue' = SUM('Cafe Sales'[Total Spent])
		formatString: `"$`"#,0.00
		lineageTag: $([guid]::NewGuid())

	measure 'Total Units' = SUM('Cafe Sales'[Quantity])
		formatString: #,0
		lineageTag: $([guid]::NewGuid())

	measure 'Transaction Count' = DISTINCTCOUNT('Cafe Sales'[Transaction ID])
		formatString: #,0
		lineageTag: $([guid]::NewGuid())

	measure 'Average Transaction Value' = DIVIDE([Total Revenue], [Transaction Count])
		formatString: `"$`"#,0.00
		lineageTag: $([guid]::NewGuid())

	measure 'Average Units per Transaction' = DIVIDE([Total Units], [Transaction Count])
		formatString: 0.00
		lineageTag: $([guid]::NewGuid())

	measure 'Revenue per Unit' = DIVIDE([Total Revenue], [Total Units])
		formatString: `"$`"#,0.00
		lineageTag: $([guid]::NewGuid())

	measure 'Known Date Transactions' = CALCULATE([Transaction Count], 'Cafe Sales'[Date Status] = `"Known`")
		formatString: #,0
		lineageTag: $([guid]::NewGuid())

	measure 'Dated Transaction Percent' = DIVIDE([Known Date Transactions], [Transaction Count])
		formatString: 0.0%
		lineageTag: $([guid]::NewGuid())

	measure 'Unknown Payment Percent' = DIVIDE(CALCULATE([Transaction Count], 'Cafe Sales'[Payment Method] = `"Unknown`"), [Transaction Count])
		formatString: 0.0%
		lineageTag: $([guid]::NewGuid())

	measure 'Unknown Location Percent' = DIVIDE(CALCULATE([Transaction Count], 'Cafe Sales'[Location] = `"Unknown`"), [Transaction Count])
		formatString: 0.0%
		lineageTag: $([guid]::NewGuid())

	column 'Transaction ID'
		dataType: string
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Transaction ID

	column Item
		dataType: string
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Item

	column Quantity
		dataType: int64
		formatString: 0
		lineageTag: $([guid]::NewGuid())
		summarizeBy: sum
		sourceColumn: Quantity

	column 'Price Per Unit'
		dataType: double
		formatString: `"$`"#,0.00
		lineageTag: $([guid]::NewGuid())
		summarizeBy: average
		sourceColumn: Price Per Unit

	column 'Total Spent'
		dataType: double
		formatString: `"$`"#,0.00
		lineageTag: $([guid]::NewGuid())
		summarizeBy: sum
		sourceColumn: Total Spent

	column 'Payment Method'
		dataType: string
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Payment Method

	column Location
		dataType: string
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Location

	column 'Transaction Date'
		dataType: dateTime
		formatString: Short Date
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Transaction Date

	column 'Month Start'
		dataType: dateTime
		formatString: MMM yyyy
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Month Start

	column Year
		dataType: int64
		formatString: 0
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Year

	column 'Month Number'
		dataType: int64
		formatString: 0
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Month Number

	column 'Month Name'
		dataType: string
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Month Name

	column 'Year Month'
		dataType: string
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Year Month

	column 'Date Status'
		dataType: string
		lineageTag: $([guid]::NewGuid())
		summarizeBy: none
		sourceColumn: Date Status

	partition 'Cafe Sales' = m
		mode: import
		source =
			let
				Source = Csv.Document(File.Contents(`"$csvPathM`"), [Delimiter = `",`", Columns = 14, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
				#`"Promoted Headers`" = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),
				#`"Changed Types`" = Table.TransformColumnTypes(#`"Promoted Headers`", {{`"Transaction ID`", type text}, {`"Item`", type text}, {`"Quantity`", Int64.Type}, {`"Price Per Unit`", type number}, {`"Total Spent`", type number}, {`"Payment Method`", type text}, {`"Location`", type text}, {`"Transaction Date`", type date}, {`"Month Start`", type date}, {`"Year`", Int64.Type}, {`"Month Number`", Int64.Type}, {`"Month Name`", type text}, {`"Year Month`", type text}, {`"Date Status`", type text}}, `"en-US`")
			in
				#`"Changed Types`"

	annotation PBI_ResultType = Table
"@
Write-Utf8NoBom (Join-Path $modelRoot "definition\tables\Cafe Sales.tmdl") ($tableTmdl + "`n")

$cultureTmdl = @"
cultureInfo en-US

	linguisticMetadata =
			{
			  `"Version`": `"1.0.0`",
			  `"Language`": `"en-US`"
			}
		contentType: json
"@
Write-Utf8NoBom (Join-Path $modelRoot "definition\cultures\en-US.tmdl") ($cultureTmdl + "`n")

Write-Json (Join-Path $reportRoot "definition.pbir") ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definitionProperties/2.0.0/schema.json'
    version = '4.0'
    datasetReference = @{ byPath = @{ path = "../$projectName.SemanticModel" } }
})
Write-Json (Join-Path $reportRoot ".platform") ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json'
    metadata = @{ type = 'Report'; displayName = 'Cafe Sales Dashboard' }
    config = @{ version = '2.0'; logicalId = [guid]::NewGuid().ToString() }
})

$reportJson = [ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/report/3.1.0/schema.json'
    themeCollection = @{ baseTheme = @{ name = 'CY25SU11'; reportVersionAtImport = @{ visual = '2.4.0'; report = '3.0.0'; page = '2.3.0' }; type = 'SharedResources' } }
    resourcePackages = @(@{ name = 'SharedResources'; type = 'SharedResources'; items = @(@{ name = 'CY25SU11'; path = 'BaseThemes/CY25SU11.json'; type = 'BaseTheme' }) })
    settings = @{ useStylableVisualContainerHeader = $true; exportDataMode = 'AllowSummarized'; defaultDrillFilterOtherVisuals = $true; allowChangeFilterTypes = $true; useEnhancedTooltips = $true; useDefaultAggregateDisplayName = $true }
}
Write-Json (Join-Path $reportRoot "definition\report.json") $reportJson
Write-Json (Join-Path $reportRoot "definition\version.json") ([ordered]@{ '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/versionMetadata/1.0.0/schema.json'; version = '2.0.0' })
Write-Json (Join-Path $reportRoot "definition\pages\pages.json") ([ordered]@{ '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.0.0/schema.json'; pageOrder = @($pageOverview, $pageDetail); activePageName = $pageOverview })

$installedBaseTheme = 'C:\Program Files\Microsoft Power BI Desktop\bin\WebView2Resources\minerva\SHAREDRESOURCES\BASETHEMES\CY25SU11.JSON'
if (Test-Path -LiteralPath $installedBaseTheme) {
    Copy-Item -LiteralPath $installedBaseTheme -Destination (Join-Path $reportRoot 'StaticResources\SharedResources\BaseThemes\CY25SU11.json') -Force
}

function Add-Page {
    param([string]$PageId, [string]$DisplayName)
    Write-Json (Join-Path $reportRoot "definition\pages\$PageId\page.json") ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/2.0.0/schema.json'
        name = $PageId
        displayName = $DisplayName
        displayOption = 'FitToPage'
        height = 720
        width = 1280
    })
}
Add-Page $pageOverview "Sales Overview"
Add-Page $pageDetail "Product and Channel Detail"

function New-ColumnField {
    param([string]$Column)
    [ordered]@{ Column = [ordered]@{ Expression = @{ SourceRef = @{ Entity = 'Cafe Sales' } }; Property = $Column } }
}
function New-MeasureField {
    param([string]$Measure)
    [ordered]@{ Measure = [ordered]@{ Expression = @{ SourceRef = @{ Entity = 'Cafe Sales' } }; Property = $Measure } }
}
function New-Projection {
    param([hashtable]$Field, [string]$Name, [switch]$Active)
    $projection = [ordered]@{ field = $Field; queryRef = "Cafe Sales.$Name"; nativeQueryRef = $Name }
    if ($Active) { $projection.active = $true }
    $projection
}
function New-TitleObject {
    param([string]$Title)
    @{ title = @(@{ properties = @{ show = @{ expr = @{ Literal = @{ Value = 'true' } } }; text = @{ expr = @{ Literal = @{ Value = "'$Title'" } } } } }) }
}
function Add-Visual {
    param([string]$PageId, [hashtable]$Visual)
    $id = $Visual.name
    Write-Json (Join-Path $reportRoot "definition\pages\$PageId\visuals\$id\visual.json") $Visual
}
function New-VisualBase {
    param([string]$Type, [int]$X, [int]$Y, [int]$Width, [int]$Height, [int]$Order)
    $id = New-Id
    [ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/2.5.0/schema.json'
        name = $id
        position = [ordered]@{ x = $X; y = $Y; z = $Order; height = $Height; width = $Width; tabOrder = $Order }
        visual = [ordered]@{ visualType = $Type }
    }
}
function Add-Card {
    param([string]$PageId, [string]$Measure, [string]$Title, [int]$X, [int]$Y, [int]$Width, [int]$Height, [int]$Order)
    $v = New-VisualBase 'cardVisual' $X $Y $Width $Height $Order
    $v.visual.query = @{ queryState = @{ Data = @{ projections = @((New-Projection (New-MeasureField $Measure) $Measure)) } } }
    $v.visual.objects = @{ labels = @(@{ properties = @{ fontSize = @{ expr = @{ Literal = @{ Value = '26D' } } }; labelDisplayUnits = @{ expr = @{ Literal = @{ Value = '0D' } } } } }) }
    $v.visual.visualContainerObjects = New-TitleObject $Title
    Add-Visual $PageId $v
}
function Add-Chart {
    param([string]$PageId, [string]$Type, [string]$Category, [string]$Measure, [string]$Title, [int]$X, [int]$Y, [int]$Width, [int]$Height, [int]$Order, [string]$Direction = 'Descending')
    $v = New-VisualBase $Type $X $Y $Width $Height $Order
    $categoryBucket = if ($Type -eq 'clusteredBarChart') { 'Category' } else { 'Category' }
    $valueBucket = if ($Type -eq 'clusteredBarChart') { 'Y' } else { 'Y' }
    $v.visual.query = [ordered]@{
        queryState = [ordered]@{
            $categoryBucket = @{ projections = @((New-Projection (New-ColumnField $Category) $Category -Active)) }
            $valueBucket = @{ projections = @((New-Projection (New-MeasureField $Measure) $Measure)) }
        }
        sortDefinition = @{ sort = @(@{ field = if ($Direction -eq 'Ascending') { New-ColumnField $Category } else { New-MeasureField $Measure }; direction = $Direction }); isDefaultSort = $true }
    }
    $v.visual.objects = @{ labels = @(@{ properties = @{ show = @{ expr = @{ Literal = @{ Value = 'true' } } }; labelDisplayUnits = @{ expr = @{ Literal = @{ Value = '0D' } } } } }) }
    $v.visual.visualContainerObjects = New-TitleObject $Title
    Add-Visual $PageId $v
}
function Add-Donut {
    param([string]$PageId, [string]$Category, [string]$Measure, [string]$Title, [int]$X, [int]$Y, [int]$Width, [int]$Height, [int]$Order)
    $v = New-VisualBase 'donutChart' $X $Y $Width $Height $Order
    $v.visual.query = @{ queryState = @{ Category = @{ projections = @((New-Projection (New-ColumnField $Category) $Category -Active)) }; Y = @{ projections = @((New-Projection (New-MeasureField $Measure) $Measure)) } }; sortDefinition = @{ sort = @(@{ field = New-MeasureField $Measure; direction = 'Descending' }); isDefaultSort = $true } }
    $v.visual.objects = @{ legend = @(@{ properties = @{ show = @{ expr = @{ Literal = @{ Value = 'true' } } } } }); labels = @(@{ properties = @{ show = @{ expr = @{ Literal = @{ Value = 'true' } } }; labelStyle = @{ expr = @{ Literal = @{ Value = "'Category, percent of total'" } } } } }) }
    $v.visual.visualContainerObjects = New-TitleObject $Title
    Add-Visual $PageId $v
}
function Add-Slicer {
    param([string]$PageId, [string]$Column, [string]$Title, [int]$X, [int]$Y, [int]$Width, [int]$Height, [int]$Order)
    $v = New-VisualBase 'slicer' $X $Y $Width $Height $Order
    $v.visual.query = @{ queryState = @{ Values = @{ projections = @((New-Projection (New-ColumnField $Column) $Column -Active)) } } }
    $v.visual.objects = @{ data = @(@{ properties = @{ mode = @{ expr = @{ Literal = @{ Value = "'Dropdown'" } } }; canSelectAll = @{ expr = @{ Literal = @{ Value = 'true' } } } } }); selection = @(@{ properties = @{ singleSelect = @{ expr = @{ Literal = @{ Value = 'false' } } } } }) }
    $v.visual.visualContainerObjects = New-TitleObject $Title
    Add-Visual $PageId $v
}

# Page 1: cleaned-data executive overview.
Add-Slicer $pageOverview 'Year Month' 'Month' 20 10 290 65 0
Add-Slicer $pageOverview 'Item' 'Item' 330 10 290 65 1
Add-Slicer $pageOverview 'Location' 'Location' 640 10 290 65 2
Add-Slicer $pageOverview 'Payment Method' 'Payment Method' 950 10 310 65 3
Add-Card $pageOverview 'Total Revenue' 'Total Revenue' 20 90 290 105 4
Add-Card $pageOverview 'Total Units' 'Units Sold' 330 90 290 105 5
Add-Card $pageOverview 'Transaction Count' 'Transactions' 640 90 290 105 6
Add-Card $pageOverview 'Average Transaction Value' 'Average Transaction Value' 950 90 310 105 7
Add-Chart $pageOverview 'lineChart' 'Month Start' 'Total Revenue' 'Monthly Revenue Trend' 20 215 760 235 8 'Ascending'
Add-Chart $pageOverview 'clusteredBarChart' 'Item' 'Total Revenue' 'Revenue by Item' 800 215 460 235 9
Add-Donut $pageOverview 'Payment Method' 'Transaction Count' 'Transactions by Payment Method' 20 470 370 230 10
Add-Donut $pageOverview 'Location' 'Total Revenue' 'Revenue by Location' 410 470 370 230 11
Add-Chart $pageOverview 'clusteredBarChart' 'Item' 'Total Units' 'Units Sold by Item' 800 470 460 230 12

# Page 2: product and channel diagnostics.
Add-Slicer $pageDetail 'Year Month' 'Month' 20 10 290 65 0
Add-Slicer $pageDetail 'Item' 'Item' 330 10 290 65 1
Add-Slicer $pageDetail 'Location' 'Location' 640 10 290 65 2
Add-Slicer $pageDetail 'Payment Method' 'Payment Method' 950 10 310 65 3
Add-Card $pageDetail 'Revenue per Unit' 'Revenue per Unit' 20 90 290 105 4
Add-Card $pageDetail 'Average Units per Transaction' 'Average Units per Transaction' 330 90 290 105 5
Add-Card $pageDetail 'Unknown Payment Percent' 'Unknown Payment Share' 640 90 290 105 6
Add-Card $pageDetail 'Unknown Location Percent' 'Unknown Location Share' 950 90 310 105 7
Add-Chart $pageDetail 'clusteredBarChart' 'Item' 'Average Transaction Value' 'Average Transaction Value by Item' 20 215 600 225 8
Add-Chart $pageDetail 'clusteredBarChart' 'Item' 'Transaction Count' 'Order Frequency by Item' 640 215 620 225 9
Add-Chart $pageDetail 'clusteredColumnChart' 'Location' 'Total Revenue' 'Revenue by Location' 20 460 390 240 10
Add-Chart $pageDetail 'clusteredColumnChart' 'Payment Method' 'Transaction Count' 'Transactions by Payment Method' 430 460 400 240 11
Add-Chart $pageDetail 'lineChart' 'Month Start' 'Total Units' 'Monthly Unit Volume' 850 460 410 240 12 'Ascending'

$theme = [ordered]@{
    name = 'Cafe Sales Clean'
    dataColors = @('#197278', '#D1495B', '#EDAe49', '#2E4057', '#4F772D', '#6D597A', '#2A9D8F', '#E76F51')
    background = '#F7F8FA'
    foreground = '#1F2933'
    tableAccent = '#197278'
}
Write-Json (Join-Path $projectRoot "CafeSalesTheme.json") $theme

$dax = @'
Total Revenue = SUM('Cafe Sales'[Total Spent])
Total Units = SUM('Cafe Sales'[Quantity])
Transaction Count = DISTINCTCOUNT('Cafe Sales'[Transaction ID])
Average Transaction Value = DIVIDE([Total Revenue], [Transaction Count])
Average Units per Transaction = DIVIDE([Total Units], [Transaction Count])
Revenue per Unit = DIVIDE([Total Revenue], [Total Units])
Known Date Transactions = CALCULATE([Transaction Count], 'Cafe Sales'[Date Status] = "Known")
Dated Transaction Percent = DIVIDE([Known Date Transactions], [Transaction Count])
Unknown Payment Percent = DIVIDE(CALCULATE([Transaction Count], 'Cafe Sales'[Payment Method] = "Unknown"), [Transaction Count])
Unknown Location Percent = DIVIDE(CALCULATE([Transaction Count], 'Cafe Sales'[Location] = "Unknown"), [Transaction Count])
'@
Write-Utf8NoBom (Join-Path $projectRoot "CafeSalesMeasures.dax") ($dax + "`n")

$readme = @"
# Cafe Sales Power BI Dashboard

Open `$projectName.pbip` in Power BI Desktop. The project imports data from:

`$dashboardCsv

Pages:
1. Sales Overview
2. Product and Channel Detail

All visuals cross-filter through Power BI interactions. The Month slicer includes an Unknown Date option; the monthly line charts naturally omit blank Month Start values, preventing 460 invalid dates from becoming a false month.

The dashboard intentionally excludes the before-cleaning dirty-values graph.
"@
Write-Utf8NoBom (Join-Path $projectRoot "README.md") ($readme + "`n")

Write-Output "Created: $dashboardCsv"
Write-Output "Created: $(Join-Path $projectRoot "$projectName.pbip")"
