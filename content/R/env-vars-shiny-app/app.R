# Start (from this folder): Rscript -e 'shiny::runApp(port = 8080, launch.browser = FALSE)'
#
# Lists the names of all environment variables of the R process (values are not shown).

library(shiny)

ui <- fluidPage(
  titlePanel("Environment variables"),
  textInput("filter", "Filter (regex on name)", ""),
  verbatimTextOutput("env")
)

server <- function(input, output, session) {
  output$env <- renderText({
    keys <- sort(names(Sys.getenv()))
    if (nzchar(input$filter)) {
      keys <- grep(input$filter, keys, value = TRUE, ignore.case = TRUE)
    }
    paste(keys, collapse = "\n")
  })
}

shinyApp(ui, server)
