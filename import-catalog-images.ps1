$ErrorActionPreference = 'Stop'

$projectRoot = 'C:\Users\User\Desktop\catalogo'
$imageDir = 'C:\Users\User\AppData\Local\Temp\catalogo-relojes-20261214\imagenes_relojes'
$csvPath = Join-Path $imageDir 'indice_imagenes.csv'
$sourceRows = Import-Csv -LiteralPath $csvPath
$filesByTitle = @{}
foreach ($row in $sourceRows) {
  if ($row.orden -eq '1') {
    $filesByTitle[$row.producto] = $row.archivo
  }
}

$aliases = @{
  'Relojes G-Fox Love Dorados (Esfera Plateada con Día y Fecha)' = '076_'
  'Relojes G-Fox Bicolor Plateado y Dorado (Esfera Clara con Día y Fecha)' = '081_'
  'Relojes G-Fox Dorados (Esfera Clara con Diseño de Panal)' = '082_'
  'Reloj Curren Blanche Plateado (Esfera Azul Clara con Detalles Brillantes)' = '077_'
  'Reloj Curren Rectangular Plateado (Esfera Negra y Números Romanos)' = '085_'
  'Reloj Curren Bicolor Plateado y Dorado (Esfera Clara con Diseño de Panal)' = '080_'
  'Reloj Curren Blanche Bicolor (Esfera Negra y Bisel con Brillantes)' = '078_'
  'Reloj Curren Blanche Azul y Dorado (Correa de Malla)' = '084_'
  'Reloj Curren Negro (Diseño Esqueleto y Detalles Rojos)' = '083_'
  'Reloj Curren Negro y Gris (Caja Tonneau con Detalles Dorados)' = '087_'
  'Reloj Curren Blanco y Oro Rosa (Bisel Negro)' = '088_'
  'Reloj Curren Plateado (Esfera Clara y Detalles Dorados)' = '086_'
  'Relojes Estilo Cartier Plateados (Números Romanos y Manecillas Azules)' = '079_'
  'Referencia genérica listada como \"reloj\"' = '089_'
}

$filesByPrefix = @{}
foreach ($prefix in $aliases.Values | Sort-Object -Unique) {
  $match = Get-ChildItem -LiteralPath $imageDir -File -Filter ($prefix + '*_1.jpg') |
    Select-Object -First 1
  if (-not $match) {
    throw "No image found for alias prefix $prefix"
  }
  $filesByPrefix[$prefix] = $match.Name
}

$htmlPath = Join-Path $projectRoot 'inicio.html'
$productNames = New-Object 'System.Collections.Generic.List[string]'
foreach ($line in [System.IO.File]::ReadAllLines($htmlPath, [System.Text.Encoding]::UTF8)) {
  if ($line -match '^\s*\["[^"]+",\s*"(?<name>.*)",\s*\d+\],?$') {
    $productNames.Add($Matches['name'])
  }
}

$mapping = New-Object 'System.Collections.Generic.List[object]'
$usedFiles = @{}
for ($index = 0; $index -lt $productNames.Count; $index++) {
  $name = $productNames[$index]
  if ($aliases.ContainsKey($name)) {
    $source = $filesByPrefix[$aliases[$name]]
  } elseif ($filesByTitle.ContainsKey($name)) {
    $source = $filesByTitle[$name]
  } else {
    throw "No ZIP image matched catalog item: $name"
  }
  if ($usedFiles.ContainsKey($source)) {
    throw "Image was matched to more than one product: $source"
  }
  $usedFiles[$source] = $true
  $sourcePath = Join-Path $imageDir $source
  if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
    throw "Mapped image does not exist: $sourcePath"
  }
  $mapping.Add([pscustomobject]@{
    Index = $index + 1
    Name = $name
    Source = $sourcePath
  })
}

if ($mapping.Count -ne 112) {
  throw "Expected 112 product images, found $($mapping.Count)"
}

$destinationDir = Join-Path $projectRoot 'assets\images\products'
if (Test-Path -LiteralPath $destinationDir) {
  throw "Destination already exists; refusing to overwrite: $destinationDir"
}
New-Item -ItemType Directory -Path $destinationDir | Out-Null
foreach ($item in $mapping) {
  $filename = '{0:D3}.jpg' -f $item.Index
  Copy-Item -LiteralPath $item.Source -Destination (Join-Path $destinationDir $filename)
}

$copiedFiles = @(Get-ChildItem -LiteralPath $destinationDir -File)
if ($copiedFiles.Count -ne 112) {
  throw "Expected 112 copied images, found $($copiedFiles.Count)"
}
Write-Output "Copied $($copiedFiles.Count) unique product images to $destinationDir"
