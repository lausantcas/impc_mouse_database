cran_packages <- c(
  "dplyr",
  "stringr",
  "purrr",
  "readr",
  "tidyr",
  "data.table",
  "tibble",
  "BiocManager"
)

for (pkg in cran_packages) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    install.packages(pkg)
  }
}

bioc_packages <- c(
  "org.Mm.eg.db",
  "AnnotationDbi",
  "IMPCdata"
)

for (pkg in bioc_packages) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    BiocManager::install(pkg)
  }
}

library(dplyr)
library(stringr)
library(purrr)
library(readr)



#create a character vector of all the csv file names
files <- list.files("./Group11/group11_data/group11_data/", pattern = "\\.csv$", full.names = TRUE)
 
sop <- read_csv("./Group11/IMPC_SOP_2026.csv", col_names = TRUE, col_types = cols(.default = col_character()))

sop <- sop %>%
  mutate(across(c(minValue, maxValue), as.integer))
min <- setNames(sop$minValue, sop$dataField)
max <- setNames(sop$maxValue, sop$dataField)

data_fields <- sop[[1]]

#assess whether the data fields in an*.csv files follow the same naming convention as the IMPC SOP
names_sample <- files[1:10] %>%
  set_names(basename(.)) %>%
  map(~ read_csv(.x,
                 col_names = FALSE,
                 col_select = 1,
                 col_types = cols(.default = col_character()),
                 trim_ws = FALSE) %>%
        pull(1) %>%
        setdiff(data_fields))
names_sample #parameter_stable_id and p_value instead of parameter_id and pvalue
#won't convert dataField names to the SOP format yet because we need to search for other kinds of discrepancies
#in the dataField column which could prevent correctly compiling the observations into one data frame


#take current naming conventions from one an*.csv file to check all other files against to find discrepancies
old_fields <- read_csv(
  files[1],
  col_names = FALSE,
  col_select = 1,
  col_types = cols(.default = col_character()),
  na = "NA",
  trim_ws = FALSE
) %>%
  pull(1)
old_fields #check the chosen reference file had no mistakes (asides from naming convention)


#read first column of all an*.csv files as plain text so nothing lost due to potential read errors
get_fields <- function(f) {
  readLines(f, warn = FALSE) %>%
    str_extract("^[^,]*") %>%
    str_remove_all('"')
}
#save any files where dataField and old_fields items don't match (order-specific)
bad_files <- files[!map_lgl(files, ~ identical(get_fields(.x), old_fields))]

bad_data <- tibble(file = basename(bad_files)) %>%
  mutate(line = map(bad_files, readLines, warn = FALSE)) %>%
  tidyr::unnest(line) %>%
  group_by(file) %>%
  mutate(line_no = row_number(), .before = line) %>%
  ungroup() %>%
  mutate(
    field  = str_remove_all(str_extract(line, "^[^,]*"), '"'), #compare everything in file row up to first comma
    status = if_else(!is.na(old_fields[line_no]) & field == old_fields[line_no], "", "MISMATCH")) %>%
    select(-field)

nrow(distinct(bad_data, file)) #only 8 files so inspect manually
View(bad_data)
#only necessary to modify file contents if values are in the wrong location because later on observations will be 
#read into a data frame by their position in the file rather than the value of dataField.
#Things needing correcting e.g. from missing commas/apostrophes, empty rows, wrong row order

#after manually inspecting:
reading_risk <- c("an1031998894.csv", "an8028640307.csv", "an8174255925.csv", "an8586019060.csv", "an8097586748.csv")

risk_files <- files[basename(files) %in% reading_risk]
ok_files    <- setdiff(files, risk_files)

#read only the risk files as text so they can be edited
risk_contents <- risk_files %>%
  set_names(basename(.)) %>%
  map(readLines)

risk_contents[["an1031998894.csv"]][20] <- '"analysis_id","an1031998894"'

risk_contents[["an8028640307.csv"]][9] <- '"lacz_blood","No data"'
risk_contents[["an8028640307.csv"]] <- append(
  risk_contents[["an8028640307.csv"]], '"lacz_brain","no expression"', after = 9)

risk_contents[["an8174255925.csv"]] <- append(
  risk_contents[["an8174255925.csv"]], '"analysis_id","an8174255925"', after = 19)

risk_contents[["an8586019060.csv"]][17] <- '"lacz_skeletal_muscle","No data"'

risk_contents[["an8097586748.csv"]][9] <- '"lacz_blood","tissue not available"'

#read the ok csv files directly and read the character vector risk_contents
read_one <- function(..., filename) {
  #creating 1-row data table because fread is faster than readr functions
  data <- data.table::fread(..., header = FALSE, colClasses = "character", 
                            na.strings = "NA", #turn literal "NA" strings into true NA
                            strip.white = FALSE, showProgress = FALSE)
  as.list(data[[2]]) %>% #keep only the observations
    setNames(old_fields) %>% #assign column names from old convention
    data.table::as.data.table() %>% #turn list back into 1-row data table as rbindlist is faster than dplyr bind_rows
    .[, file_id := sub("\\.csv$", "", filename)] #file name column added to check against analysis_id later on
}

unchanged_list <- map(ok_files, ~ read_one(.x, filename = basename(.x)))
changed_list <- imap(risk_contents, ~ read_one(text = paste(.x, collapse = "\n"), filename = .y))

#compile all the data into a tibble data frame so works well with tidyverse
analysis_table_unclean <- data.table::rbindlist(c(unchanged_list, changed_list), use.names = TRUE) %>%
  tibble::as_tibble()

analysis_table <- analysis_table_unclean




names(analysis_table)[names(analysis_table) == "parameter_stable_id"] <- sop[6, "dataField"]
names(analysis_table)[names(analysis_table) == "p_value"] <- sop[8, "dataField"]




#will converting pvalue to double create any NAs:
analysis_table %>%
  filter(!is.na(pvalue), is.na(suppressWarnings(as.double(pvalue)))) %>%
  distinct(pvalue) #no

analysis_table <- analysis_table %>%
  mutate(pvalue = as.double(pvalue))

#convert p-values above 1 or below 0 as NAs
analysis_table <- analysis_table %>%
  mutate(pvalue = if_else(between(pvalue, min["pvalue"], max["pvalue"]), pvalue, NA_real_))





#removing potential leading and trailing whitespace from all items
analysis_table <- analysis_table %>% mutate(across(everything(), ~ str_trim(.x, side = "left")))
analysis_table <- analysis_table %>% mutate(across(everything(), ~ str_trim(.x, side = "right")))



#check analysis_id against file name to fix incorrect values
analysis_id_dirty <- analysis_table %>% filter(analysis_id != file_id) %>% dplyr::select(file_id, analysis_id)
analysis_table <- analysis_table %>%
  mutate(analysis_id = if_else(analysis_id %in% "8392160234", "an8392160234", analysis_id))
analysis_id_dirty <- analysis_table %>% filter(analysis_id != file_id) %>% dplyr::select(file_id, analysis_id)
#manual check: all remaining rows in analysis_id_dirty have file_id with trailing "_1" 
#check analysis_id matches file_id ignoring "_1"
nrow(analysis_id_dirty) == nrow(analysis_id_dirty %>% filter(str_starts(file_id, analysis_id))) #TRUE
#remove file_id column from analysis_table
analysis_table <- analysis_table %>% dplyr::select(-file_id)

#check every analysis_id value follows the appropriate format & length
analysis_table %>% summarise(all(str_detect(analysis_id, "^an[0-9]{10}$"))) %>% pull() #TRUE
#SOP says min and max is 15, but also mentions 12 characters long, which corresponds to the data
#15 was ignored




#the values listed in IMPC_SOP_2026.csv for strain_names, life_stages and lacz_* have been copied into another 
#csv file to extract individual values easily from tabular structure
#sop_values <- read_csv("./Group11/SOP_values.csv", col_names = TRUE, col_types = cols(.default = col_character()))
#strain_names <- sop_values$strain_name
#life_stages <- unique(na.omit(sop_values$mouse_life_stage))
#lacz <- unique(na.omit(sop_values[["lacz_*"]]))


strain_names <- c("B6Brd;B6Dnk;B6N-Tyr<c-Brd>", "C57BL/6Brd-Tyr<c-Brd>", "C57BL/6Dnk", "C57BL/6JTyr;C57BL/6N", "C57BL/6N", "C57BL/6NCrl", "C57BL/6NJ", "C57BL/6NTac", "C57BL/6NTacDen")
life_stages <- c("E12.5", "E15.5", "E18.5", "E9.5", "Early adult", "Late adult", "Middle aged adult")
lacz <- c("No data", "ambiguous", "expression", "imageOnly", "no expression", "tissue not available")



#All strain_name values adhere to SOP values:
analysis_table %>% summarise(sum(!strain_name %in% strain_names, na.rm = TRUE)) %>% pull() #returns 0



#The values in vectors life_stages and lacz remain unique after you remove spaces, capitalisation and special characters
#remove these features from these vectors and from analysis_table$mouse_life_stage and analysis_table$lacz_* 
#Then can match analysis_table values with SOP values without typos interfering
#Then replace matched values in analysis_table with correct SOP values

strip <- function(x) {
  str_to_lower(str_replace_all(x, "[^A-Za-z0-9]", ""))
}

replace_clean <- function(x, standard) {
  to_match <- !is.na(x) & !x %in% standard
  
  matches <- match(strip(x[to_match]), strip(standard))
  
  x[to_match][!is.na(matches)] <- standard[matches[!is.na(matches)]]
  x
}

analysis_table <- analysis_table %>% mutate(mouse_life_stage = replace_clean(mouse_life_stage, life_stages))
#number of non-NA and non-SOP items left:
analysis_table %>% filter(!is.na(mouse_life_stage) & !mouse_life_stage %in% life_stages) %>% nrow() #returns 0
cat('Number of mouse_life_stage items lost: ', sum(is.na(analysis_table_unclean$mouse_life_stage)) - sum(is.na(analysis_table$mouse_life_stage)))


#strip() also removes all non-letter typos from lacz_* because no numbers in unclean data to begin with:
lacz_cols <- str_subset(names(analysis_table), "^lacz")
analysis_table %>% summarise(across(all_of(lacz_cols), ~ sum(str_detect(.x, "[0-9]"), na.rm = TRUE))) #no numbers in any row of all lacz columns

analysis_table <- analysis_table %>% mutate(across(all_of(lacz_cols), ~ replace_clean(.x, standard = lacz)))
#Check number of non-NA and non-SOP items left:
analysis_table %>%
  filter(!if_all(all_of(lacz_cols), ~ is.na(.x) | .x %in% lacz)) %>%
  nrow()
#returns 0
cat(
  "Number of lacz_* items lost: ",
  sum(is.na(dplyr::select(analysis_table_unclean, all_of(lacz_cols)))) -
    sum(is.na(dplyr::select(analysis_table, all_of(lacz_cols))))
) # returns 0




#check all gene_accession_id values follow the correct format
#the numbers in curly brackets ensure correct length stated in SOP
analysis_table %>% summarise(all(str_detect(gene_accession_id, "^MGI:[0-9]{5,7}$"))) %>% pull() #TRUE



#unique accession ids stored to input into org.Mm.eg.db Bioconductor package
#it can match MGI gene accession ids to their main gene symbol alongside synonyms
accession_ids <- analysis_table %>% distinct(gene_accession_id) %>% pull()
#the package uses format 'MGI:MGI:123456789' so appending extra 'MGI:' to the ids for query
query_ids <- str_c("MGI:",accession_ids)

library(org.Mm.eg.db)

#store ids from analysis_table alongside MGI symbol & aliases
id_synonyms <- as_tibble(AnnotationDbi::select(
  org.Mm.eg.db,
  keys = query_ids,
  keytype = "MGI",
  columns = c("SYMBOL", "ALIAS")
))

#to stop AnnotationDbi from masking dplyr
library(dplyr)

#Check all query ids got matched with MGI gene symbols:
id_synonyms %>% summarise(n_distinct(MGI)) %>% pull() == length(query_ids) #TRUE

#remove additional "MGI:"
id_synonyms <- id_synonyms %>%
  mutate(MGI = str_sub(MGI, start = 5))

#get rows in analysis_table where gene_symbol does not equal MGI gene symbol or any aliases for the same id
get_unmatched <- function(analysis_table, id_synonyms) {
  unmatched_symbols <- analysis_table %>%
    left_join(
      id_synonyms,
      by = c("gene_accession_id" = "MGI")
    ) %>%
    group_by(gene_accession_id, gene_symbol) %>%
    filter(!any(gene_symbol == ALIAS, na.rm = TRUE)) %>% # ALIAS column also lists main symbol
    ungroup() %>%
    dplyr::select(gene_accession_id, gene_symbol, ALIAS)
  return(unmatched_symbols)
}

get_matched <- function(analysis_table, unmatched_symbols) {
  matched_symbols <- analysis_table %>%
    filter(!is.na(gene_symbol)) %>%
    anti_join(
      unmatched_symbols %>% dplyr::distinct(gene_accession_id, gene_symbol),
      by = c("gene_accession_id", "gene_symbol")
    ) %>%
    dplyr::distinct(gene_accession_id, gene_symbol)
  return(matched_symbols)
}

unmatched_symbols <- get_unmatched(analysis_table, id_synonyms)
matched_symbols <- get_matched(analysis_table, unmatched_symbols)


#for analysis_table rows that are in unmatched_symbols, but which share same accession id as other row in
#matched_symbols, gene symbol is replaced with matched value
analysis_table <- analysis_table %>%
  left_join(
    unmatched_symbols %>%
      dplyr::distinct(gene_accession_id, gene_symbol) %>%
      dplyr::rename(unmatched_symbol = gene_symbol) %>%
      left_join(
        matched_symbols %>%
          group_by(gene_accession_id) %>%
          dplyr::summarise(replacement = dplyr::first(gene_symbol), .groups = "drop"),
        by = "gene_accession_id"
      ),
    by = c("gene_accession_id", "gene_symbol" = "unmatched_symbol")
  ) %>%
  mutate(gene_symbol = coalesce(replacement, gene_symbol)) %>%
  dplyr::select(-replacement)

#then re-assign unmatched_ and matched_symbols
unmatched_symbols <- get_unmatched(analysis_table, id_synonyms)
matched_symbols <- get_matched(analysis_table, unmatched_symbols)

#analysis_table rows that remain in unmatched_symbols have their gene symbol replaced with correct symbol/alias
#that  most resembles it
#same symbol/alias is selected for multiple rows with same accession id
gene_replacements <- unmatched_symbols %>%
  dplyr::filter(!is.na(ALIAS)) %>%
  dplyr::group_by(gene_accession_id, ALIAS) %>%
  dplyr::summarise(
    distance = min(adist(tolower(ALIAS), tolower(gene_symbol))),
    .groups = "drop"
  ) %>%
  dplyr::group_by(gene_accession_id) %>%
  dplyr::slice_min(distance, n = 1, with_ties = FALSE) %>%
  dplyr::ungroup() %>%
  dplyr::select(gene_accession_id, replacement = ALIAS)

analysis_table <- analysis_table %>%
  left_join(gene_replacements, by = "gene_accession_id") %>%
  mutate(
    gene_symbol = if_else(
      is.na(gene_symbol) & is.na(replacement),
      NA_character_,
      coalesce(replacement, gene_symbol)
    )
  ) %>%
  dplyr::select(-replacement)

analysis_table <- analysis_table %>%
  left_join(
    id_synonyms %>%
      dplyr::distinct(MGI, SYMBOL),
    by = c("gene_accession_id" = "MGI")
  ) %>%
  mutate(gene_symbol = coalesce(gene_symbol, SYMBOL)) %>%
  dplyr::select(-SYMBOL)

#check all gene symbols are acceptable length
all(between(str_length(analysis_table$gene_symbol),
             min["gene_symbol"], max["gene_symbol"]), na.rm = TRUE) #TRUE

#check all gene symbols in analysis_table correspond to accession id
unmatched_symbols <- get_unmatched(analysis_table, id_synonyms)
matched_symbols <- get_matched(analysis_table, unmatched_symbols)
setequal(unique(analysis_table$gene_symbol),unique(matched_symbols$gene_symbol)) #TRUE


#check for rows with same accession id but diff appropriate synonyms
inconsistent <- analysis_table %>%
  group_by(gene_accession_id) %>%
  summarise(n_symbols = n_distinct(gene_symbol), .groups = "drop") %>%
  filter(n_symbols > 1)

nrow(inconsistent) == 0 #FALSE

#replace these rows in analysis_table with main gene symbol from MGI
symbol_lookup <- id_synonyms %>% distinct(MGI, SYMBOL)
analysis_table <- analysis_table %>%
  left_join(symbol_lookup, by = c("gene_accession_id" = "MGI")) %>%
  mutate(gene_symbol = if_else(gene_accession_id %in% inconsistent$gene_accession_id & !is.na(SYMBOL),
                               SYMBOL, gene_symbol)) %>%
  dplyr::select(-SYMBOL)

#check for remaining inconsistencies:
inconsistent <- analysis_table %>%
  group_by(gene_accession_id) %>%
  summarise(n_symbols = n_distinct(gene_symbol), .groups = "drop") %>%
  filter(n_symbols > 1)

nrow(inconsistent) == 0 #TRUE







#remove any repeated special characters from allele_symbol:
analysis_table <- analysis_table %>%
  mutate(allele_symbol = str_replace_all(allele_symbol, "([^A-Za-z0-9])\\1+", "\\1"))

#inserting correct gene symbol into allele_symbol before first "<"
analysis_table <- analysis_table %>%
  mutate(allele_symbol = if_else(
    !is.na(gene_symbol) & str_detect(allele_symbol, "<") %in% TRUE,
    str_c(gene_symbol, str_extract(allele_symbol, "<.*")),
    allele_symbol
  ))
  
#remove any non-letter characters directly following  "<"
analysis_table <- analysis_table %>%
  mutate(allele_symbol = str_replace(allele_symbol, "^([^<]*<)[^A-Za-z]+(?=[A-Za-z])", "\\1"))

#"<" must be followed by "tm" or "Gt", and "tm" must be followed by a number:
analysis_table <- analysis_table %>%
  mutate(
    allele_symbol = allele_symbol %>%
      str_replace("^([^<]*<[^A-Za-z]*)T", "\\1t") %>%
      str_replace("(?i)^([^<]*<[^A-Za-z]*t)[^m>]*m", "\\1m") %>%
      str_replace("^([^<]*<[^A-Za-z]*)g", "\\1G") %>%
      str_replace("^([^<]*<[^A-Za-z]*G)[^t>]*t", "\\1t") %>%
      str_replace("^([^<]*<tm)[^0-9>(]*(?=[0-9])", "\\1")
  )



#manually inspect which allele symbols are missing at least one bracket:
#no_bracket <- analysis_table %>%
#  +     filter(!str_detect(allele_symbol, fixed("(")) | !str_detect(allele_symbol, fixed(")")))
#all entries containing a project acronym have "(" preceding it

#find any entries not ending in ">"
#no_close <- analysis_table %>%
#  filter(!str_ends(allele_symbol, fixed(">"))) # no rows; all allele symbols end with ">"


#recognised letter sequences
project_codes <- c("EUCOMM", "NCOM", "KOMP", "IST12471H5")
lab_codes <- c("Tigm", "Wtsi", "Vlcg", "Hmgu", "Mbp", "J", "Narl", "Mfgc")

#match project codes + Narl (as allele symbols containing Narl don't have project code)
#allows up to 1 unwanted character between each letter and ignores letter casing
restore_seq <- function(x, seq, max_gap = 1, junk = ".") {
  chars   <- str_split(seq, "")[[1]]
  pattern <- str_c("(?i)",
                   str_c("\\Q", chars, "\\E", collapse = str_c(junk, "{0,", max_gap, "}")))
  str_replace_all(x, pattern, function(m) rep(seq, length(m)))
}

restore_codes <- function(x, codes, ...) {
  pos  <- str_locate(x, "<")[, "start"]
  tail <- str_sub(x, pos + 1)
  tail <- purrr::reduce(codes[order(-str_length(codes))],
                 function(t, s) restore_seq(t, s, ...),
                 .init = tail)
  if_else(!is.na(pos), str_c(str_sub(x, 1, pos), tail), x)
}


analysis_table <- analysis_table %>%
  mutate(allele_symbol = restore_codes(allele_symbol, c(project_codes, "Narl")))


#add correct brackets around project symbol
project_brackets <- function(x, codes) {
  pattern <- str_c("^([^<]*<.*?)\\(?(",
                   str_c("\\Q", codes, "\\E", collapse = "|"),
                   ")\\)?")
  str_replace(x, pattern, "\\1(\\2)")
}

analysis_table <- analysis_table %>%
  mutate(allele_symbol = project_brackets(allele_symbol, project_codes))

#remove special characters except "." or any "." followed by non-number, and make letters lowercase
#in the allele code section:
code_regex <- str_c("Narl|\\(?(?:",
                    str_c("\\Q", project_codes, "\\E", collapse = "|"),
                    ")")

analysis_table <- analysis_table %>%
  mutate(allele_symbol = str_replace(
    allele_symbol,
    str_c("(?<=<.{2}).*?(?=", code_regex, ")"),
    function(m) m %>%
      str_to_lower() %>%
      str_remove_all("[^a-z0-9.]") %>%
      str_remove_all("\\.(?![0-9])")
  ))



#remove non-letters following Narl or ), before ">" 
marker_regex <- str_c("\\((?:",
                      str_c("\\Q", project_codes, "\\E", collapse = "|"),
                      ")\\)|Narl")

analysis_table <- analysis_table %>%
  mutate(
    .lt   = str_locate(allele_symbol, "<")[, "end"],
    .rest = str_sub(allele_symbol, .lt + 1),
    .mend = .lt + str_locate(.rest, marker_regex)[, "end"],
    .last = str_length(allele_symbol) - 1,
    .seg  = str_sub(allele_symbol, .mend + 1, .last) %>% str_remove_all("[^A-Za-z]"),
    allele_symbol = if_else(
      (.mend < .last) %in% TRUE,
      str_c(str_sub(allele_symbol, 1, .mend),
            str_to_upper(str_sub(.seg, 1, 1)),
            str_to_lower(str_sub(.seg, 2)),
            str_sub(allele_symbol, .last + 1)),
      allele_symbol
    )
  ) %>%
  dplyr::select(-.lt, -.rest, -.mend, -.last, -.seg)

#check any rows without correct project code or Narl lab code
project_regex <- str_c("\\((", str_c("\\Q", project_codes, "\\E", collapse = "|"), ")\\)")

bad_format <- analysis_table %>%
  filter(!str_detect(allele_symbol, project_regex) & !str_detect(allele_symbol, fixed("Narl")))

#Check all contain right lab codes at end, before ">"
lab_regex <- str_c("(", str_c("\\Q", lab_codes, "\\E", collapse = "|"), ")>$")

bad_lab <- analysis_table %>%
  filter(!str_detect(allele_symbol, lab_regex) %in% TRUE)

sum(is.na(analysis_table_unclean$allele_symbol)) ==  sum(is.na(analysis_table_unclean$allele_symbol)) #TRUE

#check all allele symbols correct length:
all(between(str_length(analysis_table$allele_symbol),
            min["allele_symbol"], max["allele_symbol"]), na.rm = TRUE) #TRUE


#capitalise parameter_id, remove any non "_" special characters, and remove duplicate, leading and trailing "_"
analysis_table <- analysis_table %>%
  mutate(parameter_id = parameter_id %>%
  str_to_upper() %>%
  str_remove_all("[^A-Z0-9_]") %>%
  str_replace_all("_{2,}", "_") %>%
  str_remove_all("^_+|_+$"))
  
#check parameter_id  correct length
all(between(str_length(analysis_table$parameter_id),
            min["parameter_id"], max["parameter_id"]), na.rm = TRUE) #TRUE

#check parameter_name correct length
all(between(str_length(analysis_table$parameter_name),
            min["parameter_name"], max["parameter_name"]), na.rm = TRUE) #TRUE

#checking parameter_id is correct based on parameter_name:
#select unique parameter ids
get_distinct_param_id <- function(analysis_table) {
  param_id_distinct <- analysis_table %>%
    filter(!is.na(parameter_id)) %>%
    distinct(parameter_id) %>%
    pull(parameter_id)
  return(param_id_distinct)
}

param_id_distinct <- get_distinct_param_id(analysis_table)
  
library(IMPCdata)
#IMPCdata package returns NA if parameter id input does not match a parameter name in the IMPC database

get_param_id_names <- function(param_id_distinct) {
  param_id_name <- tibble(
    parameter_id = param_id_distinct,
    impc_name = lapply(param_id_distinct, function(id)
      unlist(suppressWarnings(
        getName("parameter_stable_id", "parameter_name", id)
      ), use.names = FALSE))
  ) %>%
    tidyr::unnest_longer(impc_name, keep_empty = TRUE)
  return(param_id_name)
}

param_id_name <- get_param_id_names(param_id_distinct)
#Save parameter_id values that don't match an IMPC parameter name

get_na_param_ids <- function(param_id_name) {
  na_ids <- param_id_name %>%
    filter(is.na(impc_name)) %>%
    pull(parameter_id)
  
  return(na_ids)
}

na_ids <- get_na_param_ids(param_id_name)

#inspect mismatches
get_param_id_mismatches <- function(analysis_table, na_ids) {
  mismatch <- analysis_table %>%
    filter(parameter_id %in% na_ids)
  
  return(mismatch)
}

mismatch <- get_param_id_mismatches(analysis_table, na_ids)


#create character vector of all pipeline codes in our dataset of parameter ids:
pipelines <- c("ESLIM", "HMGULA", "HRWL", "HRWLIP", "HRWLLA", "IMPC", "ICS", "ICSLA", "JAX", "JAXLA", "MGP", "TCP", "UCD", "CCP")
#ids starting with 'ESLIM_' are the only ones which should be followed by numbers

#remove any "_" that interrupt the pipeline code at the start of parameter_id
fuzzy <- map_chr(pipelines[order(-str_length(pipelines))],
                 ~ str_c(str_split_1(.x, ""), collapse = "_?"))

pipeline_regex <- str_c("^(?:", str_c(fuzzy, collapse = "|"), ")(?![A-Za-z])")

analysis_table <- analysis_table %>%
  mutate(parameter_id = if_else(
    parameter_id %in% na_ids,
    str_replace(parameter_id, pipeline_regex, function(m) str_remove_all(m, "_")),
    parameter_id
  ))

#following the first "_" in parameter_id, the next two "_" must be followed by 3 letters/numbers
analysis_table <- analysis_table %>%
  mutate(parameter_id = if_else(
    parameter_id %in% na_ids,
    parameter_id %>%
      # after the 1st "_": drop any "_" within the next 3 characters
      str_replace("^[^_]*_.{0,3}",
                  function(m) str_c(str_extract(m, "^[^_]*_"),
                                    str_remove_all(str_remove(m, "^[^_]*_"), "_"))) %>%
      # after the 2nd "_": the same again
      str_replace("^[^_]*_[^_]*_.{0,3}",
                  function(m) str_c(str_extract(m, "^[^_]*_[^_]*_"),
                                    str_remove_all(str_remove(m, "^[^_]*_[^_]*_"), "_"))),
    parameter_id
  ))

#remove any "_" following the third "_":
analysis_table <- analysis_table %>%
  mutate(parameter_id = if_else(
    parameter_id %in% na_ids,
    str_replace(parameter_id, "^[^_]*_[^_]*_[^_]*_.*",
                function(m) str_c(str_extract(m, "^[^_]*_[^_]*_[^_]*_"),
                                  str_remove_all(str_remove(m, "^[^_]*_[^_]*_[^_]*_"), "_"))),
    parameter_id
  ))

#remove all but the first three characters following the last "_":
analysis_table <- analysis_table %>%
  mutate(parameter_id = if_else(
    parameter_id %in% na_ids,
    str_replace(parameter_id, "^([^_]*_[^_]*_[^_]*_.{0,3}).*", "\\1"),
    parameter_id
  ))

#search again which parameter_id values still do not match with their parameter name:
param_id_distinct <- get_distinct_param_id(analysis_table)
param_id_name <- get_param_id_names(param_id_distinct)
na_ids <- get_na_param_ids(param_id_name)
mismatch <- get_param_id_mismatches(analysis_table, na_ids)

#reinsert hyphens into mismatched ids beginning with M-G-P:
analysis_table <- analysis_table %>%
  mutate(
    parameter_id = if_else(
      parameter_id %in% na_ids,
      str_replace_all(parameter_id, "MGP", "M-G-P"),
      parameter_id
    )
  )

#check if these have caused them to match parameter name:
param_id_distinct <- get_distinct_param_id(analysis_table)
param_id_name <- get_param_id_names(param_id_distinct)
na_ids <- get_na_param_ids(param_id_name)
mismatch <- get_param_id_mismatches(analysis_table, na_ids)


#only one mismatched parameter_id is left (IMPC_GEO_004_001). manually looking up on IMPC website shows this is 
#actually paired with the correct parameter name. getName() just failed to match them. So leave unchanged in analysis_table

#convert the remaining unmatched parameter ids into NAs:
#analysis_table <- analysis_table %>%
#  mutate(parameter_id = if_else(
#    parameter_id %in% na_ids,
#    NA_character_,
#    parameter_id
#  ))

#inspect parameter names starting with lowercase letters
lowercase_param <- analysis_table %>%
  filter(str_detect(parameter_name, "^[a-z]"))
#several parameter names with matched parameter ids begin with lowercase letters so the casing of parameter names won't be changed









#check all rows containing the query genes from unclean data have stayed in the clean data
query_genes <- c("Cog2", "Myof", "Lpcat2b", "Ifng", "Tspyl2") 

query_gene_mismatches <- analysis_table_unclean %>%
  filter(gene_symbol %in% query_genes) %>%
  dplyr::select(analysis_id, unclean_gene_symbol = gene_symbol) %>%
  left_join(
    analysis_table %>%
      dplyr::select(analysis_id, clean_gene_symbol = gene_symbol),
    by = "analysis_id"
  ) %>%
  filter(
    is.na(clean_gene_symbol) |
      unclean_gene_symbol != clean_gene_symbol
  ) #empty







#remove any duplicate rows
analysis_table <- unique(analysis_table)

#inspect rows where analysis_id is still not unique
duplicate_analysis <- analysis_table %>%
  filter(duplicated(analysis_id) | duplicated(analysis_id, fromLast = TRUE))

#if duplicate analysis_id rows have any NA, replace with the other row's value if not NA
analysis_table <- analysis_table %>%
  group_by(analysis_id) %>%
  tidyr::fill(everything(), .direction = "downup") %>%
  ungroup()

#remove new duplicate rows
analysis_table <- unique(analysis_table)

#check if any duplicate analysis ids remain
duplicate_analysis <- analysis_table %>%
  filter(duplicated(analysis_id) | duplicated(analysis_id, fromLast = TRUE)) #none


#write analysis_table into csv file for loading into database through RStudio
#turn NA into "NA" string value for loading back into R e.g. for RShiny
readr::write_csv(analysis_table, "./Group11/analysis_table_clean.csv", na = "NA")

