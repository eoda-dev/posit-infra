# Start (from this folder): Rscript -e 'shiny::runApp(port = 8080, launch.browser = FALSE)'
#
# Prints all environment variables of the R process, like `printenv`.

library(shiny)

ui <- fluidPage(
  titlePanel("Environment variables"),
  textInput("filter", "Filter (regex on name or value)", ""),
  verbatimTextOutput("env")
)

server <- function(input, output, session) {
  output$env <- renderText({
    env <- Sys.getenv()
    lines <- paste0(names(env), "=", unname(env))
    if (nzchar(input$filter)) {
      lines <- grep(input$filter, lines, value = TRUE, ignore.case = TRUE)
    }
    paste(lines, collapse = "\n")
  })
}

shinyApp(ui, server)
