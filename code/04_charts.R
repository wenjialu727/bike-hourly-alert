if(.Platform$OS.type=="windows" && !l10n_info()[["UTF-8"]])invisible(Sys.setlocale("LC_CTYPE","Chinese_China.utf8"))
source("code/04_charts_utf8.R",encoding="UTF-8")
