$file = 'D:\Havion Projects\mobile_shop\lib\services\shop_store.dart'
$c = Get-Content $file -Raw

if ($c -match 'todayMobileAccessorySalesTotal') {
    Write-Host 'Already present - no change needed'
    exit 0
}

# Use the unique method signature as the anchor instead of the comment
$anchor = '  double todayServiceSalesTotal()'
$insert = "  double todayMobileAccessorySalesTotal() =>`r`n      todayMobileSalesTotal() + todayAccessorySalesTotal();`r`n`r`n"

$c = $c.Replace($anchor, $insert + $anchor)
[System.IO.File]::WriteAllText($file, $c, [System.Text.Encoding]::UTF8)
Write-Host 'Inserted todayMobileAccessorySalesTotal successfully'
