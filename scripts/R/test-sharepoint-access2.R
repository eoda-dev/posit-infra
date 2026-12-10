if (!requireNamespace("Microsoft365R", quietly = TRUE)) {
  install.packages("Microsoft365R")
}

library(Microsoft365R)

site <- get_sharepoint_site(
  site_url = Sys.getenv("SHAREPOINT_SITE_URL"),
  tenant = Sys.getenv("AZURE_TENANT_ID"),
  app = Sys.getenv("AZURE_APP_ID"),
  password = Sys.getenv("AZURE_CLIENT_SECRET"),
  scopes = ".default",
  auth_type = "client_credentials"
)

# print(site$list_drives())

drv <- site$get_drive()

print(drv$list_files())
