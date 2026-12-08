# Start (from this folder): Rscript -e 'shiny::runApp(port = 8080, launch.browser = FALSE)'
#
# Lists the files in a SharePoint document library via Microsoft365R (read-only).
#
# Uses an Entra ID app registration with the client credentials flow. The app needs
# the Graph application permission Sites.Read.All (or Sites.Selected) with admin consent.
#
# Environment variables:
#   AZURE_TENANT_ID      Entra ID tenant ID
#   AZURE_APP_ID         application (client) ID
#   AZURE_CLIENT_SECRET  client secret
#   SHAREPOINT_SITE_URL  e.g. https://contoso.sharepoint.com/sites/team
#   SHAREPOINT_FOLDER    folder in the default document library (default: "/", the root)
#
# See also https://connect-test.eoda.tech/__docs__/admin/integrations/oauth-integrations/microsoft/
#
library(shiny)
library(Microsoft365R)

site_url <- Sys.getenv("SHAREPOINT_SITE_URL")
folder <- Sys.getenv("SHAREPOINT_FOLDER", "/")

# Runs once when the app starts, not per user session; keep the error if it fails
drv <- tryCatch({
  site <- get_sharepoint_site(
    site_url  = site_url,
    tenant    = Sys.getenv("AZURE_TENANT_ID"),
    app       = Sys.getenv("AZURE_APP_ID"),
    password  = Sys.getenv("AZURE_CLIENT_SECRET"),
    scopes    = "https://graph.microsoft.com/.default",
    auth_type = "client_credentials"
  )
  site$get_drive()
}, error = function(e) e)

ui <- fluidPage(
  titlePanel("SharePoint files"),
  sidebarLayout(
    sidebarPanel(
      p(strong("Site: "), if (nzchar(site_url)) site_url else "(not set)"),
      p(strong("Folder: "), folder),
      actionButton("refresh", "Refresh")
    ),
    mainPanel(
      uiOutput("status"),
      tableOutput("files")
    )
  )
)

server <- function(input, output, session) {
  result <- reactive({
    input$refresh
    if (inherits(drv, "error")) return(drv)
    tryCatch(drv$list_files(folder), error = function(e) e)
  })

  output$status <- renderUI({
    res <- result()
    if (inherits(res, "error")) {
      tags$pre(paste("Error:", conditionMessage(res)))
    } else {
      p(nrow(res), "items")
    }
  })

  output$files <- renderTable({
    res <- result()
    if (!inherits(res, "error")) {
      res$size_kb <- round(res$size / 1024, 1)
      res[, c("name", "isdir", "size_kb")]
    }
  })
}

shinyApp(ui, server)
