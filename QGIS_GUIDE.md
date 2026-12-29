# QGIS guide for a beginner on a Mac

You will make two maps from `outputs/bengaluru_wards.gpkg`: an error map and a tree cover map. Menu names can differ a little between QGIS versions. These steps were written from general knowledge of QGIS and were not tested on this computer, because QGIS was not installed here.

## 1. Install
1. Go to https://qgis.org, choose Download, and get the long term release for macOS.
2. Open the downloaded file and drag QGIS into Applications.
3. Open QGIS. If macOS blocks it, open System Settings > Privacy & Security, scroll down and click **Open Anyway**.

## 2. Open the data
1. Choose **Project > New**.
2. Choose **Layer > Add Layer > Add Vector Layer**.
3. Next to Vector Dataset(s), click **...** and choose `outputs/bengaluru_wards.gpkg`. Click **Add**.
4. Select all four layers: `old_wards`, `new_wards`, `indicators`, `errors`. Click **Add Layers**, then **Close**.
5. The bottom right corner should show **EPSG:32643**. If not, click it, search for 32643, select it and click OK.
6. Choose **Project > Save As** and make a new folder called `qgis` in this project. Save as `qgis/bengaluru_wards.qgz`.

## 3. Style the error map
1. In the Layers panel, untick everything except `errors`.
2. Double-click `errors` and open the **Symbology** tab.
3. At the top, change Single Symbol to **Graduated**.
4. Set Value to `err_built_pct`.
5. Click the arrow next to Color ramp, choose **RdBu**, then click the arrow again and choose **Invert Color Ramp**. Blue is now low and red is high.
6. Set Mode to **Equal Interval** and Classes to **7**. Click **Classify** if the list is empty.
7. Double-click each range in the Values column and type these limits, from top to bottom:

   | Lower | Upper | Legend text |
   |---|---|---|
   | -100 | -50 | Below -50% |
   | -50 | -25 | -50 to -25% |
   | -25 | -10 | -25 to -10% |
   | -10 | 10 | -10 to 10% |
   | 10 | 25 | 10 to 25% |
   | 25 | 50 | 25 to 50% |
   | 50 | 200 | Above 50% |

   If QGIS changes the neighbouring ranges while you type, untick **Link class boundaries** first.
8. Double-click each Legend entry and type the text from the table.
9. To make outlines thin, click the box next to **Symbol**, click **Simple Fill**, and set Stroke width to 0.1 and Stroke color to grey.
10. Click **OK**. Compare with `outputs/map_errors.png`, right side. They should show the same pattern.

## 4. Style the tree cover map
1. Untick `errors` and tick `indicators`.
2. Double-click `indicators`, open **Symbology** and choose **Graduated**.
3. Set Value to `tree_pct` and Color ramp to **Greens**.
4. Set Classes to 5 and type these limits: 0 to 5, 5 to 10, 10 to 20, 20 to 30, 30 to 100.
5. Set thin outlines as before and click **OK**.
6. Save with **Cmd + S**.

## 5. Make the error map page
1. Tick only `errors`. Right-click it and choose **Zoom to Layer(s)**.
2. Choose **Project > New Print Layout**. Name it `Error map`.
3. Choose **Add Item > Add Map** and drag a large box on the page.
4. In **Item Properties** for the map, tick **Lock layers** and **Lock styles for layers**. This stops the map changing when you turn layers on and off later.
5. **Title:** choose **Add Item > Add Label**, drag a box at the top, and type `Error in estimated population, built-up land method`.
6. **Legend:** choose **Add Item > Add Legend** and drag a box. In Item Properties, untick **Auto update** and remove every layer except `errors` with the red minus button. Double-click the layer name and change it to `Error, % of official population`.
7. **Scale bar:** choose **Add Item > Add Scale Bar** and drag a box. Set the units to Kilometers and the fixed width to 5 units.
8. **North arrow:** choose **Add Item > Add North Arrow** and drag a small box.
9. **Sources:** add another label at the bottom with this text:

   `Sources: New wards and Census 2011, OpenCity. Old wards, DataMeet (CC BY-SA 2.5 India). Land cover, © ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium (CC BY 4.0). Projection: EPSG:32643.`

10. Check that no item covers another.

## 6. Export the error map
1. Choose **Layout > Export as Image**.
2. Save as `qgis/error_map.png`. Set the resolution to 300 dpi and click **Save**.

## 7. Make and export the tree cover map
1. Go back to the main window. Untick `errors` and tick `indicators`.
2. Choose **Project > New Print Layout** and name it `Tree cover map`.
3. Repeat part 5 with the title `Tree cover by ward, 2021`. Keep only `indicators` in the legend and name it `Tree cover, % of ward area`. In the sources text, leave out the census and old wards, because this map does not use them.
4. Export as `qgis/tree_cover_map.png`.
5. Save the project again.

## 8. Final check
- Click a ward with **View > Identify Features** and compare it with the same row in `outputs/ward_estimates.csv`.
- Each PNG should have a title, legend with units, scale bar, north arrow and sources.

## If something goes wrong
- **Blank map:** right-click the layer and choose Zoom to Layer(s).
- **Some wards have no colour:** their value is outside your ranges. Widen the first or last range.
- **Layout does not update:** click the refresh button in the layout window.
- **GeoPackage is locked when you rerun the R scripts:** close QGIS first.
