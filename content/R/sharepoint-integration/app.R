# Start (from this folder): Rscript -e 'shiny::runApp(port = 8080, launch.browser = FALSE)'
#
# Lists the lists of a SharePoint site via the SharePoint REST API, using the
# viewer's credentials from a Posit Connect OAuth integration.
# Locally, the access token is read from SHAREPOINT_TOKEN.
#
# See also https://connect-test.eoda.tech/__docs__/admin/integrations/oauth-integrations/microsoft/

library(shiny)
library(httr2)
library(bslib)
library(connectapi)

ui <- page_sidebar(
  title = "SharePoint Site Lists",
  sidebar = sidebar(
    title = "SharePoint site URL",
    textInput("sp_site", "SharePoint site", placeholder = "https://my-sharepoint-site.sharepoint.com", value = Sys.getenv("SHAREPOINT_SITE")),
    actionButton("submit", "Submit")
    ),
  layout_columns(
    card(
      card_header("Results"),
      verbatimTextOutput("results")
    )
  )
)


server <- function(input, output, session) {

  # check if running on Posit Connect
  # note: use RSTUDIO_PRODUCT (deprecated) for Connect versions < 2025.02.0
  if (Sys.getenv("POSIT_PRODUCT") == "CONNECT") {
    # initialize Connect API client
    client <- connect()
    # read the user-session-token header
    user_session_token <- session$request$HTTP_POSIT_CONNECT_USER_SESSION_TOKEN
    # grab the OAuth Integration access token using the session token
    credentials <- get_oauth_credentials(client, user_session_token)
    token <- credentials$access_token
  } else {
    # grab the access token from the SHAREPOINT_TOKEN env var if running locally
    token <- Sys.getenv("SHAREPOINT_TOKEN")
  }

  # only request sharepoint site lists when the submit button is selected
  observeEvent(input$submit, {
    # do not allow an empty value for the sharepoint site URL
    req(input$sp_site)
    # form the lists endpoint
    path <- paste0(input$sp_site, "/_api/web/lists")
    # request the lists endpoint
    resp <- httr2::request(path) |>
      httr2::req_headers("Accept" = "application/json;odata=verbose") |>
      httr2::req_auth_bearer_token(token) |>
      # to avoid HTTP response error codes being surfaced as R errors
      httr2::req_error(is_error = ~FALSE) |>
      httr2::req_perform()
    # check the HTTP response code
    http_code <- httr2::resp_status(resp)
    if (http_code == 200) {
      # format response body now that we have the HTTP status code
      resp <- httr2::resp_body_json(resp)
      # save lists request results
      lists <- resp$d$results
      # create a dataframe using the list title and GUID
      df <- tibble::tibble(
        Title = sapply(lists, function(x) x$Title),
        Id = sapply(lists, function(x) x$Id)
      )
      # create and format a simple table of lists data
      rows <- apply(df, 1, function(row) paste(row, collapse = " | "))
      table <- paste(c("Title | Id", rows), collapse = "\n")
      # output the table
      output$results <- renderText({
        table
      })}
    # output the unexpected HTTP code
    if (http_code != 200) {
    output$results <- renderText({
      error <- paste0("Received non-200 HTTP response code: ", http_code)
      error
    })}
  })
}


shinyApp(ui, server)
