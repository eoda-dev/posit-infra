# /opt/connect-supervisor/supervisor.sh Rscript test-sharepoint-access.R
#
if (!requireNamespace("AzureAuth", quietly = TRUE)) {
  install.packages("AzureAuth")
}

library(AzureAuth)

test_site <- function(tok) {
  library(Microsoft365R)

  site <- get_sharepoint_site(
    site_url = Sys.getenv("SHAREPOINT_SITE_URL"),
    token    = tok
  )
  drv <- site$get_drive()

  print(drv$list_files())
}

tok <- get_azure_token(
  resource  = "https://graph.microsoft.com",
  tenant    = Sys.getenv("AZURE_TENANT_ID"),
  app       = Sys.getenv("AZURE_APP_ID"),
  password  = Sys.getenv("AZURE_CLIENT_SECRET"),
  auth_type = "client_credentials"
)

claims <- jsonlite::fromJSON(
  rawToChar(jose::base64url_decode(strsplit(tok$credentials$access_token, "\\.")[[1]][2]))
)
message("aud: ", claims$aud, "\n") # should be https://graph.microsoft.com or 00000003-0000-0000-c000-000000000000
message("tenant: ", claims$tid, "\n") # should be your tenant ID
message("roles:")
print(claims$roles) # should contain e.g. Sites.Read.All / Sites.ReadWrite.All


# test_site(tok)
