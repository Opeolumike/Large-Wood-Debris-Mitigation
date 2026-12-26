# Project Title: Large Wood on the River Torridge
# Builds the interactive web map as a static page (docs/index.html) for GitHub Pages.
# Date: December 2026 (replaces the Shiny app, which loaded slowly in the browser)

# Load libraries
library(leaflet)
library(sf)
library(terra)
library(RColorBrewer)
library(htmlwidgets)

## Load large wood, river, bridge and analysis data, converted to EPSG:4326
river <- st_read("RiverTorridge.shp", quiet = TRUE) |>
  st_transform(crs = 4326) |>
  st_zm(drop = TRUE, what = "ZM")
bridges          <- st_transform(st_read("DevonBridgeClipped.shp", quiet = TRUE), crs = 4326)
clusters         <- st_transform(st_read("LW_Clusters.shp", quiet = TRUE), crs = 4326)
nearest_distance <- st_transform(st_read("NearestDistance.shp", quiet = TRUE), crs = 4326)
catchers         <- st_transform(st_read("LargeWood_Catchers.shp", quiet = TRUE), crs = 4326)

# Rasters
heatmap <- project(rast("Heatmap.tif"), crs(river))
slope   <- project(rast("Slope.tif"), crs(river))
aspect  <- project(rast("Aspect.tif"), crs(river))

## Colour palettes
# One colour for each large wood cluster
num_clusters <- length(unique(clusters$CLUSTER_ID))
pal_clusters <- colorFactor(palette = colorRampPalette(brewer.pal(12, "Paired"))(num_clusters),
                            domain = clusters$CLUSTER_ID)

# Colour scales for the heatmap, slope and aspect, based on their data ranges
pal_heatmap <- colorNumeric(palette = "inferno", domain = na.omit(values(heatmap)), na.color = "transparent")
pal_slope   <- colorNumeric("YlOrRd", domain = na.omit(values(slope)), na.color = "transparent")
pal_aspect  <- colorNumeric(palette = "Spectral", domain = c(0, 360), na.color = "transparent")

## Build the Leaflet map
map_title <- "<strong>Large Wood on the River Torridge</strong>"

web_map <- leaflet() |>

  # Set initial view
  setView(lng = -4.200000, lat = 51.050000, zoom = 10) |>

  # Base maps (User can toggle between these). None needs an API key.
  # The grey map makes the heatmap, slope and aspect colours easier to read.
  addProviderTiles(providers$OpenStreetMap, group = "OpenStreetMap") |>
  addProviderTiles(providers$Esri.WorldGrayCanvas, group = "Grey Map") |>
  addProviderTiles(providers$Esri.WorldImagery, group = "Satellite Imagery") |>

  # River Torridge
  addPolylines(data = river, color = "#FF00FF", weight = 3, opacity = 0.8,
               group = "River Torridge",
               highlightOptions = highlightOptions(bringToFront = TRUE)) |>

  # Bridges
  addCircleMarkers(data = bridges, color = "#000000", fillColor = "#A020F0", fillOpacity = 1,
                   weight = 2, radius = 4, group = "Bridges") |>

  # Large wood catchers
  addCircleMarkers(data = catchers, color = "#000000", fillColor = "#FFA800", fillOpacity = 1,
                   weight = 2, radius = 6, group = "LW Catchers") |>

  # Large wood clusters
  addCircleMarkers(data = clusters, color = "#000000", fillColor = ~pal_clusters(CLUSTER_ID),
                   fillOpacity = 0.6, radius = 6, group = "LW Clusters",
                   popup = ~paste("Cluster ID:", CLUSTER_ID)) |>

  # Nearest distance lines from clusters to bridges
  addPolylines(data = nearest_distance, color = "#0000FF", weight = 3, opacity = 0.7,
               group = "Nearest Distance") |>

  # Heatmap, slope and aspect rasters
  addRasterImage(heatmap, colors = pal_heatmap, opacity = 0.7, group = "Heatmap") |>
  addRasterImage(slope, colors = pal_slope, opacity = 0.7, group = "Slope") |>
  addRasterImage(aspect, colors = pal_aspect, opacity = 0.7, group = "Aspect") |>

  ## Legends
  addLegend(pal = pal_aspect, values = c(0, 360), title = "Aspect (Degrees)",
            position = "bottomleft", labFormat = labelFormat(suffix = "°"), group = "Aspect") |>
  addLegend(pal = pal_slope, values = na.omit(values(slope)), title = "Slope (Degrees)",
            position = "bottomleft", group = "Slope") |>
  addLegend(pal = pal_heatmap, values = na.omit(values(heatmap)), title = "Heatmap",
            position = "bottomleft", group = "Heatmap") |>

  # Map title
  addControl(html = map_title, position = "topleft") |>

  ## Layer control
  addLayersControl(
    baseGroups = c("OpenStreetMap", "Grey Map", "Satellite Imagery"),
    overlayGroups = c("River Torridge", "Bridges", "LW Clusters", "Heatmap",
                      "Nearest Distance", "LW Catchers", "Aspect", "Slope"),
    options = layersControlOptions(collapsed = FALSE)
  ) |>

  # Show only the River Torridge when the map loads
  hideGroup(c("Bridges", "LW Clusters", "Heatmap", "Nearest Distance",
              "LW Catchers", "Aspect", "Slope"))

## Save the map as a static web page for GitHub Pages
# The page and its "lib" folder go in docs/, next to the CNAME file for the custom domain
dir.create("docs", showWarnings = FALSE)
saveWidget(web_map, file = file.path(getwd(), "docs", "index.html"),
           selfcontained = FALSE, libdir = "lib",
           title = "Large Wood on the River Torridge")

print("Success: Web map saved to docs/index.html")
