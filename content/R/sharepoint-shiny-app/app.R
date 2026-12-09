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
#   SHAREPOINT_SITE_URL  optional default for the site URL input,
#                        e.g. https://contoso.sharepoint.com/sites/team
#
# Site URL and folder (default "/", the root of the default document library) are set in the UI.
#
# See also https://connect-test.eoda.tech/__docs__/admin/integrations/oauth-integrations/microsoft/
#
library(shiny)
library(Microsoft365R)

# Drives already opened, keyed by site URL, shared by all sessions of this process
drives <- new.env()

get_drive <- function(site_url) {
  if (is.null(drives[[site_url]])) {
    site <- get_sharepoint_site(
      site_url  = site_url,
      tenant    = Sys.getenv("AZURE_TENANT_ID"),
      app       = Sys.getenv("AZURE_APP_ID"),
      password  = Sys.getenv("AZURE_CLIENT_SECRET"),
      scopes    = ".default",
      auth_type = "client_credentials"
    )
    drives[[site_url]] <- site$get_drive()
  }
  drives[[site_url]]
}

ui <- fluidPage(
  titlePanel("SharePoint files"),
  sidebarLayout(
    sidebarPanel(
      textInput(
        "site_url", "Site URL",
        value = Sys.getenv("SHAREPOINT_SITE_URL"),
        placeholder = "https://tenant.sharepoint.com/sites/team"
      ),
      textInput("folder", "Folder", value = "/"),
      actionButton("list", "List files")
    ),
    mainPanel(
      uiOutput("status"),
      tableOutput("files")
    )
  )
)

server <- function(input, output, session) {
  # Runs on button click, and once at start if a default site URL is set
  result <- eventReactive(input$list, {
    site_url <- trimws(input$site_url)
    req(nzchar(site_url))
    folder <- trimws(input$folder)
    if (!nzchar(folder)) folder <- "/"
    tryCatch(get_drive(site_url)$list_files(folder), error = function(e) e)
  }, ignoreNULL = FALSE)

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
