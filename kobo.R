# Read-only KoboToolbox connection. The token comes from the environment, never from code.
if (file.exists(".Renviron")) readRenviron(".Renviron")

kobo_cfg <- function() list(
  token = Sys.getenv("KOBO_TOKEN"), uid = Sys.getenv("KOBO_UID"),
  url = sub("/+$", "", Sys.getenv("KOBO_URL", "https://kf.kobotoolbox.org")),
  minutes = max(1, as.numeric(Sys.getenv("KOBO_REFRESH_MINUTES", "10"))))

kobo_on <- function() nzchar(kobo_cfg()$token) && nzchar(kobo_cfg()$uid)

kobo_get <- function(url) {
  cfg <- kobo_cfg()
  # Never send the token to any other host.
  if (!startsWith(url, paste0(cfg$url, "/"))) stop("Unexpected server address in Kobo response")
  h <- curl::new_handle(timeout = 60, followlocation = FALSE)
  curl::handle_setheaders(h, Authorization = paste("Token", cfg$token))
  r <- curl::curl_fetch_memory(url, h)
  if (r$status_code != 200) stop("KoboToolbox returned HTTP ", r$status_code)
  jsonlite::fromJSON(rawToChar(r$content), simplifyVector = FALSE)
}

kobo_form <- function() {
  cfg <- kobo_cfg()
  kobo_get(sprintf("%s/api/v2/assets/%s/?format=json", cfg$url, cfg$uid))$content
}

kobo_rows <- function() {
  cfg <- kobo_cfg()
  url <- sprintf("%s/api/v2/assets/%s/data/?format=json&limit=1000", cfg$url, cfg$uid)
  rows <- list()
  while (!is.null(url)) {
    page <- kobo_get(url)
    rows <- c(rows, page$results)
    url <- page[["next"]]
    if (!is.null(url)) url <- sub("^http://", "https://", url, ignore.case = TRUE)
    if (!is.null(url) && startsWith(cfg$url, "http://")) url <- sub("^https://", "http://", url)
  }
  if (length(rows) != page$count) stop("Incomplete download: ", length(rows), " of ", page$count)
  rows
}

COLUMNS <- c("site_id","latitude","longitude","species","elevation","CMD","landuse",
  "care_1","care_2","surv_0","height_0","surv_1","surv_2","RGR_2")

qname <- function(q) if (!is.null(q$name)) q$name else q[["$autoname"]]
questions <- function(form) Filter(function(q) !is.null(qname(q)) &&
  !grepl("^(begin|end)|^(start|end|note)$", q$type), form$survey)

# Run once: lists your form's questions so you can match them to the dashboard columns.
kobo_inspect <- function(file = "kobo_fields.csv") {
  q <- questions(kobo_form())
  names_ <- vapply(q, qname, "")
  labels <- vapply(q, function(x) paste(unlist(x$label), collapse = " | "), "")
  map <- data.frame(column = c("source_id", COLUMNS))
  map$kobo_name <- names_[match(tolower(map$column), tolower(names_))]
  map$kobo_name[is.na(map$kobo_name)] <- ""
  write.csv(map, file, row.names = FALSE)
  cat("Questions in your form:\n"); print(data.frame(kobo_name = names_, label = labels), row.names = FALSE)
  cat("\nFill the empty kobo_name cells in", file, "(source_id may stay empty).\n")
  invisible(map)
}

# Translate one Kobo answer (saved value or its labels) into the source coding.
canon <- function(col, value, labels, species) {
  if (is.null(value) || !nzchar(value)) return(NA_character_)
  seen <- trimws(c(value, labels))
  low <- tolower(seen)
  if (any(low %in% c("na", "data unavailable"))) return(NA_character_)
  if (col == "species") {
    hit <- intersect(sub("[[:space:]].*$", "", seen), species)
  } else {
    dict <- switch(col,
      landuse = c("secondary"="secondary", "secondary forest"="secondary", "coffee"="coffee",
        "shaded coffee plantation"="coffee", "pasture"="pasture"),
      care_1 = , care_2 = c("full"="full", "full care"="full", "limited"="limited",
        "limited care"="limited", "no"="no", "no care"="no"),
      surv_0 = , surv_1 = , surv_2 = c("1"="1", "alive"="1", "0"="0", "dead"="0"),
      NULL)
    if (is.null(dict)) return(value)
    hit <- unname(dict[low[low %in% names(dict)]])
  }
  if (!length(hit)) stop("Unrecognised answer for ", col, ": ", value)
  hit[1]
}

kobo_table <- function(form, rows, species, map_file = "kobo_fields.csv") {
  if (!file.exists(map_file)) stop("Run kobo_inspect() first to create ", map_file)
  if (!length(rows)) stop("The Kobo project has no submissions")
  map <- read.csv(map_file, colClasses = "character", na.strings = NULL)
  field <- setNames(trimws(map$kobo_name), map$column)
  q <- questions(form); names(q) <- vapply(q, qname, "")
  absent <- COLUMNS[!(field[COLUMNS] %in% names(q))]
  if (length(absent)) stop("Not matched to a form question: ", paste(absent, collapse = ", "))
  labels_for <- function(name, value) {
    list_name <- q[[name]]$select_from_list_name
    if (is.null(list_name) || is.null(value)) return(character(0))
    for (ch in form$choices) if (identical(ch$list_name, list_name) && identical(qname(ch), value))
      return(unlist(ch$label))
    character(0)
  }
  # Submission keys include group paths, so compare the last part only.
  rows <- lapply(rows, function(r) { names(r) <- sub("^.*/", "", names(r)); r })
  column <- function(col) vapply(rows, function(r) {
    v <- r[[field[[col]]]]; if (!is.null(v)) v <- as.character(v)
    canon(col, v, labels_for(field[[col]], v), species)
  }, "")
  out <- as.data.frame(setNames(lapply(COLUMNS, column), COLUMNS))
  for (col in setdiff(COLUMNS, c("species","landuse","care_1","care_2"))) {
    number <- suppressWarnings(as.numeric(out[[col]]))
    if (any(is.na(number) & !is.na(out[[col]]))) stop("Non-numeric value in ", col)
    out[[col]] <- number
  }
  id <- field["source_id"]
  ids <- if (!is.na(id) && nzchar(id)) vapply(rows, function(r) as.numeric(r[[id]] %||% NA), 0)
    else vapply(rows, function(r) as.numeric(r[["_id"]]), 0)
  if (anyNA(ids) || anyDuplicated(ids)) stop("Record IDs are missing or repeated")
  out$source_id <- ids
  out[order(out$source_id), ]
}
`%||%` <- function(a, b) if (is.null(a)) b else a

# One download is shared by all visitors until the refresh interval has passed.
.kobo <- new.env()
kobo_sync <- function(prepare, snapshot) {
  age <- if (is.null(.kobo$tried)) Inf else as.numeric(difftime(Sys.time(), .kobo$tried, units = "mins"))
  if (age >= kobo_cfg()$minutes * 0.9) {
    .kobo$tried <- Sys.time()
    result <- tryCatch({
      raw <- kobo_table(kobo_form(), kobo_rows(), names(sp))
      d <- prepare(raw)
      same <- match(d$source_id, snapshot$source_id)
      differs <- vapply(seq_len(nrow(d)), function(i) !is.na(same[i]) &&
        !isTRUE(all.equal(unname(as.list(d[i, COLUMNS])), unname(as.list(snapshot[same[i], COLUMNS])))), TRUE)
      list(d = d, note = sprintf("Live from KoboToolbox: %d records, synced %s UTC. Compared with the Dryad snapshot: %d new, %d changed, %d absent.",
        nrow(d), format(Sys.time(), "%Y-%m-%d %H:%M", tz = "UTC"), sum(is.na(same)), sum(differs),
        sum(!snapshot$source_id %in% d$source_id)))
    }, error = function(e) list(error = conditionMessage(e)))
    if (is.null(result$error)) .kobo$good <- result
    .kobo$error <- result$error
  }
  good <- .kobo$good
  list(d = if (is.null(good)) snapshot else good$d,
    ok = is.null(.kobo$error),
    note = if (is.null(.kobo$error)) good$note else paste0("Kobo sync failed (", .kobo$error, "). Showing ",
      if (is.null(good)) "the Dryad snapshot." else "the last successful download."))
}
