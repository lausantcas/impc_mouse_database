library(DBI)
library(RMariaDB)
library(dplyr)
library(readr)

setwd("~/Documents/UNI/KCL/DATA CLEANING & MANAGEMENT/COURSEWORK/R_CODE/") #change to own working directory



#########################################################################################################################################
# In this script:
#
# 1. MySQL connection
# 2. Functions for data loading
# 3. Populate LAYER 0 tables
# 4. Populate LAYER 1 tables
# 5. Populate LAYER 2 tables
# 6. Populate LAYER 3 tables
# 7. Populate LAYER 4 tables
# 8. Query data and MySQL disconnect
#
#   NOTE: tables have been populated in the same order as the order of creation in the SQL script to be able to be followed easily
#         and so that parent tables populate before child in foreign key relationships to avoid errors
#########################################################################################################################################



#########################################################################################################################################
# 1. MySQL connection
#########################################################################################################################################

con <- dbConnect(
  MariaDB(),
  host = "localhost",
  user = "root",
  password = readline("MySQL password: "), #asks for password in the console
  dbname = "database11"
)

#########################################################################################################################################
# 2. Functions for data loading and file import
#########################################################################################################################################

#FUNCTION to read and ensure that all NA and blank values are read as actual NAs on import
read_clean <- function(file) {
  read.csv(file, na.strings = c("NA", ""), check.names = FALSE) #check.names keeps the headers the same instead of importing files with dots
}

#pass this function to all files to import with clean NAs
#TXT files
disease_info <- read_clean("./CLEANED/disease_info_clean.csv") #change the file locations as applies after setwd
bespokeTask_hml <- read_clean("./CLEANED/bespokeTask_clean.csv")
impc_parameter <- read_clean("./CLEANED/impc_parameter_description_clean.csv")
impc_procedure <- read_clean("./CLEANED/impc_procedure_clean.csv")

collab_query_genes <- read.csv("group11_query_genes.csv", header = FALSE, 
                               col.names = c("Gene Symbol"), check.names = FALSE) #used this here instead as the original file was correctly formatted and only needed import and to add column name

#CSV files
analysis_csvs <- read_clean("./CLEANED/analysis_table_clean.csv")



#FUNCTION to load R data frame into existing SQL table
append_rows <- function(table, df) {
  dbWriteTable(con, #gives the database
               table, #table to write to in MySQL
               df, #R data frame to use
               append = TRUE, #adds the data rows to the table without messing with the constraints and set up in SQL
               row.names = FALSE) #stops R from adding its own row numbers as extra column
}


#FUNCTION to fill a simple lookup table (pk + one value column) with the unique values, then read it back so that R knows which PK belongs to which value
  #allows for relationship between values to be mapped onto SQL database
fill_lookup <- function(table, column, values) {
  values <- sort(unique(values[!is.na(values)])) #takes all unique values, excluding NAs
  df <- data.frame(values) #makes one column into data frame so that dbWriteTable() accepts it
  names(df) <- column #renames column to real MySQL column name to avoid mismatch errors
  append_rows(table, df) #inserts the rows from the created one column data frame
  dbReadTable(con, table) #reads back the table so that R knows which key MySQL gave each value, this allows for further relationship mapping between later tables
}


#FUNCTION to turn a column of values into a column of primary keys
  #lookup = a table read back from MySQL (PK in column 1, value in column 2)
pk_for <- function(lookup, values) {
  lookup[[1]][match(values, lookup[[2]])] #looks into SQL database and matches what row the foreign key points to and the value in the current table
}


#########################################################################################################################################
# 3. Populate LAYER 0 tables
#########################################################################################################################################

#mouse_gene_jt table
mouse_gene_jt_lk <- fill_lookup("mouse_gene_jt", "mouse_gene_name_symbol", #table, column to use from SQL to fill in
                           c(analysis_csvs$gene_symbol, disease_info$`Mouse Gene`, bespokeTask_hml$`Gene name`)) #what columns and from what data frame to take values from


#########################################################################################################################################
# 4. Populate LAYER 1 tables
#########################################################################################################################################

#DO_association_jt table
do_terms <- unique(disease_info[, c("DO term name associated with human gene", 
                                    "DO term ID associated with human gene")]) #selects unique rows from the selected columns in disease_info
names(do_terms) <- c("DO_term_name_associated_with_human_gene",
                     "DO_term_ID_associated_with_human_gene") #changes column names to match MySQL columns exactly
append_rows("DO_association_jt", do_terms) #adds rows to the table
DO_association_jt_lk <- dbReadTable(con, "DO_association_jt") #looks back to MySQL table to import back to R as a df that includes the corresponding primary key column for future foreign key references


#collaborator_query_gene table
query_genes <- sort(unique(collab_query_genes$`Gene Symbol`)) #stores unique query genes
append_rows("collaborator_query_gene", data.frame(
  collab_query_gene = query_genes,
  mouse_gene_pk = pk_for(mouse_gene_jt_lk, query_genes) #adds rows to table and populates matching foreign key values
)) 
collab_query_lk <- dbReadTable(con, "collaborator_query_gene") #for later referral in R for primary keys from this table


#last_common_ancestor table
last_common_ancestor_lk <- fill_lookup("last_common_ancestor", "last_common_ancestor", 
                           c(bespokeTask_hml$`Last common ancestor with Human`, bespokeTask_hml$`Last common ancestor with Vervet-AGM`))


#homology_type table
homology_type_lk <- fill_lookup("homology_type", "homology_type",
                           c(bespokeTask_hml$`Human homology type`, bespokeTask_hml$`Vervet-AGM homology type`))


#MGI_mouse_jt table
mgi_gene_paired <- rbind( #rbind used to keep together relationship of the MGI to the mouse gene symbol and also combine these relationships across the data frames
  data.frame(mgi_mouse = analysis_csvs$gene_accession_id, symbol = analysis_csvs$gene_symbol), #takes values to combine from both analysis and disease data frames
  data.frame(mgi_mouse = disease_info$`MGI Mouse Gene ID`, symbol = disease_info$`Mouse Gene`) #pairs together MGI mouse and mouse gene symbol as neither can be NULL as per the sql schema
)

mgi_gene_paired <- mgi_gene_paired[!duplicated(mgi_gene_paired$symbol), ] #removes duplicate rows to enforce unique

genotype_mgi <- data.frame(mgi_mouse = disease_info$`Mouse genotype IDs associated with DO term`, symbol = disease_info$`Mouse Gene`) #takes the MGI also present in the Mouse DO genotypes as these will refer later on in the table to the FK, reduces duplicates stored in the database
mgi_all <- rbind(mgi_gene_paired, genotype_mgi) #combines the MGIs from the already created dataframe and the genotype MGIs
mgi_all <- mgi_all[!is.na(mgi_all$mgi_mouse) & !duplicated(mgi_all$mgi_mouse), ] #remove duplicates and NAs prior to loading data into database

append_rows("MGI_mouse_jt", data.frame(
  mgi_mouse = mgi_all$mgi, #adds MGI values to SQL table
  mouse_gene_pk = pk_for(mouse_gene_jt_lk, mgi_all$symbol) #adds relationship of the mouse_gene and the primary key those are stored in
))
MGI_mouse_jt_lk <- dbReadTable(con, "MGI_mouse_jt") #looks back to store the primary keys in R that correspond for later use


#mouse_gene_stable_id table
mouse_gene_stable_id_lk <- fill_lookup("mouse_gene_stable_id", "gene_stable_id", 
                                       bespokeTask_hml$`Gene stable ID`)

#parameterID_jt table
parameterID_jt_lk <- fill_lookup("parameterID_jt", "parameterID", 
                                 c(analysis_csvs$parameter_id, impc_parameter$parameterId))

#mouse_life_stage table
mouse_life_stage_lk <- fill_lookup("mouse_life_stage", "mouse_life_stage", 
                                   analysis_csvs$mouse_life_stage)

#allele_symbol table
allele_symbol_lk <- fill_lookup("allele_symbol", "allele_symbol", 
                                analysis_csvs$allele_symbol)

#strain_name table
strain_name_lk <- fill_lookup("strain_name", "strain_name", 
                              analysis_csvs$strain_name)

#impcParameter_jt table
impcParameter_jt_lk <- fill_lookup("impcParameter_jt", "impcParameterOrigId", 
                                   c(impc_parameter$impcParameterOrigId, impc_procedure$impcParameterOrigId))



#########################################################################################################################################
# 5. Populate LAYER 2 tables
#########################################################################################################################################

#human_gene_stable_ID
human_gene_stable_ID_lk <- fill_lookup("human_gene_stable_ID", "human_gene_stable_ID",
                                       bespokeTask_hml$`Human gene stable ID`)

#mouse_genotype_ID_x_DO
  #only need to fill in the foreign keys here
genotype_ID_x_DO <- unique(disease_info[, c("DO term ID associated with human gene", "Mouse genotype IDs associated with DO term")]) #get the rows and values to tell R what primary keys are needed from other tables to then be able to populate this one
append_rows("mouse_genotype_ID_x_DO", data.frame( #gets the primary keys in the original tables and populates the foreign keys here
  DO_association_pk = DO_association_jt_lk$DO_association_pk[match(genotype_ID_x_DO$`DO term ID associated with human gene`, DO_association_jt_lk$DO_term_ID_associated_with_human_gene)], #does not use pk_for as the field we are populating from does not sit on column 2 so pk_for would be using wrong column
  mgi_mouse_pk = pk_for(MGI_mouse_jt_lk, genotype_ID_x_DO$`Mouse genotype IDs associated with DO term`)
))

#HGNC_ID_human
HGNC_ID_human_lk <- fill_lookup("HGNC_ID_human", "HGNC_ID_human", 
                                disease_info$`HGNC ID for human gene`)

#human_gene_name
human_gene_name_lk <- fill_lookup("human_gene_name", "human_gene_name",
                                  disease_info$`Human Gene Name`)

#human_gene_symbol
human_gene_symbol_lk <- fill_lookup("human_gene_symbol", "human_gene_symbol",
                                    c(disease_info$`Human Gene Symbol`, bespokeTask_hml$`Human gene name`)) #human gene name in bespoke is actually human symbol, this was a mistake in naming by the creator of the dataset

#vervet_amg_gene_name
vervet_amg_gene_name_lk <- fill_lookup("vervet_amg_gene_name", "vervet_amg_gene_name",
                                       bespokeTask_hml$`Vervet-AGM gene name`)

#vervet_amg_gene_stable_id
vervet_amg_gene_stable_id_lk <- fill_lookup("vervet_amg_gene_stable_id", "vervet_amg_gene_stable_id",
                                            bespokeTask_hml$`Vervet-AGM gene stable ID`)

#last_ancestor_jt
  #first need to get the primary keys to populate the foreign key columns in this table, new columns added to bespoke dataset to do this
bespokeTask_hml$human_lca_pk <- pk_for(last_common_ancestor_lk, bespokeTask_hml$`Last common ancestor with Human`)
bespokeTask_hml$vervet_lca_pk <- pk_for(last_common_ancestor_lk, bespokeTask_hml$`Last common ancestor with Vervet-AGM`)
bespokeTask_hml$human_homology_pk <- pk_for(homology_type_lk, bespokeTask_hml$`Human homology type`)
bespokeTask_hml$vervet_homology_pk <- pk_for(homology_type_lk, bespokeTask_hml$`Vervet-AGM homology type`)

lca_cols <- c("human_lca_pk", "vervet_lca_pk", "human_homology_pk", "vervet_homology_pk") #hold all columns in same place
lca_unique_cols <- unique(bespokeTask_hml[, lca_cols]) #filter out to only hold the unique combinations of all the relationships between these columns to reduce repetitions and simplify data held
names(lca_unique_cols) <- c("last_common_ancestor_with_human", "last_common_ancestor_with_vervet_amg",
                            "human_homology_type", "vervet_amg_homology_type") #change the names of the columns to match those in the SQL
append_rows("last_ancestor_jt", lca_unique_cols) #append all the rows to the SQL

  #after unique(), last_ancestor_jt holds each combination once, and MySQL has given each one a key. 
  #every row of the bespokeTask_hml data now needs to know which combination key it belongs to, so that human, vervet_amg and species_homology tables can point to it.
last_ancestor_jt_lk <- dbReadTable(con, "last_ancestor_jt")
make_key <- function(df) paste(df[[1]], df[[2]], df[[3]], df[[4]], sep = "|") #creates a function to reduce errors
                                                                              #function takes the combinations of each column and combines them, separated by | into a single cell per row, eg. "3|3|1|1"
bespokeTask_hml$ancestry_pk <- last_ancestor_jt_lk$last_ancestor_jt_pk[
  match(make_key(bespokeTask_hml[, lca_cols]), make_key(last_ancestor_jt_lk[, 2:5])) #this now takes the non-unique column combos and matches them to the key for the unique columns
]

#mouse
mouse_rows <- bespokeTask_hml[!duplicated(bespokeTask_hml$`Gene stable ID`), c("Gene stable ID", "Gene name")] #stores the unique rows using unique from mouse gene stable ids in bespoke to only hold each gene once, keeping only the stable id and gene symbol columns
                                                                                                              #calls mouse gene name again as name despite being a symbol
mouse_mgi <- mgi_gene_paired$mgi_mouse[match(mouse_rows$`Gene name`, mgi_gene_paired$symbol)] #matches the gene symbols back to the MGI values
append_rows("mouse", data.frame(
  mouse_gene_pk = pk_for(mouse_gene_jt_lk, mouse_rows$`Gene name`),
  mgi_mouse_pk = pk_for(MGI_mouse_jt_lk, mouse_mgi),
  mouse_gene_stable_pk = pk_for(mouse_gene_stable_id_lk, mouse_rows$`Gene stable ID`)
))
mouse_lk <- dbReadTable(con, "mouse")

bespokeTask_hml$mouse_pk <- mouse_lk$mouse_pk[match(pk_for(mouse_gene_stable_id_lk, bespokeTask_hml$`Gene stable ID`), mouse_lk$mouse_gene_stable_pk)] #bespoke rows now get matching mouse_pk to mouse gene stable ID

#lacZ_status
lacz_cols <- grep("^lacz_", names(analysis_csvs), value = TRUE) #creates a column holding all the lacZ column names instead of typing them all out
lacz_status_lk <- fill_lookup("lacZ_status", "lacZ_status", 
                              unlist(analysis_csvs[lacz_cols])) #unlist here collects all the values across the columns as the function expects a single data frame column rather than collecting them from across columns

#analysis_table
append_rows("analysis_table", data.frame(
  analysisID = analysis_csvs$analysis_id,
  parameter_ID_pk = pk_for(parameterID_jt_lk, analysis_csvs$parameter_id),
  mouse_gene_symbol_pk = pk_for(mouse_gene_jt_lk, analysis_csvs$gene_symbol),
  gene_accession_ID_MGI_pk = pk_for(MGI_mouse_jt_lk, analysis_csvs$gene_accession_id),
  allele_symbol_pk = pk_for(allele_symbol_lk, analysis_csvs$allele_symbol),
  strain_name_pk = pk_for(strain_name_lk, analysis_csvs$strain_name),
  p_value = analysis_csvs$pvalue,
  parameter_name = analysis_csvs$parameter_name,
  mouse_life_stage_pk = pk_for(mouse_life_stage_lk, analysis_csvs$mouse_life_stage)
))

#IMPC_procedure
append_rows("IMPC_procedure", data.frame(
  name = impc_procedure$name,
  description = impc_procedure$description,
  isMandatory = impc_procedure$isMandatory,
  impcParameterOrigId = pk_for(impcParameter_jt_lk, impc_procedure$impcParameterOrigId)
))

#IMPC_parameter_description
append_rows("IMPC_parameter_description", data.frame(
  parameter_ID_pk = pk_for(parameterID_jt_lk, impc_parameter$parameterId),
  name = impc_parameter$name,
  description = impc_parameter$description,
  impcParameterOrigId = pk_for(impcParameter_jt_lk, impc_parameter$impcParameterOrigId)
))



#########################################################################################################################################
# 6. Populate LAYER 3 tables
#########################################################################################################################################

#human
  #need to link rows to mouse_pk, only the ones that have a human homolog, and to a disease term where there is one in the data
  #join relations by gene symbol as human gene can have several DO terms
  #one row per mouse gene x human gene x DO term
human_rows <- bespokeTask_hml[!is.na(bespokeTask_hml$`Human gene stable ID`), ] #keeps only rows with human homolog, excluding NAs
human_rows <- human_rows[!duplicated(human_rows[, c("Gene stable ID", "Human gene stable ID")]), ] #remove duplicates to have unique values
DO_by_gene <- unique(disease_info[, c("Human Gene Symbol", "DO term ID associated with human gene")]) #remove duplicate pairs
human_rows <- merge(human_rows, DO_by_gene, 
                    by.x = "Human gene name", #human gene symbol in bespokeTask
                    by.y = "Human Gene Symbol", #human gene symbol in disease info
                    all.x = TRUE) #matches rows by human gene symbol, all.x = TRUE keeps all rows even NAs as otherwise homolog rows with no disease info would be dropped

human_info <- unique(disease_info[, c("Human Gene Symbol", "Human Gene Name", "HGNC ID for human gene")])
IDx <- match(human_rows$`Human gene name`, human_info$`Human Gene Symbol`)

append_rows("human", data.frame(
  mouse_pk = human_rows$mouse_pk,
  last_common_ancestor_pk = human_rows$ancestry_pk,
  human_gene_symbol_pk = pk_for(human_gene_symbol_lk, human_rows$`Human gene name`),
  human_gene_name = pk_for(human_gene_name_lk, human_info$`Human Gene Name`[IDx]),
  HGNC_ID_human_pk = pk_for(HGNC_ID_human_lk, human_info$`HGNC ID for human gene`[IDx]),
  human_gene_stable_ID_pk = pk_for(human_gene_stable_ID_lk, human_rows$`Human gene stable ID`),
  DO_association_pk = DO_association_jt_lk$DO_association_pk[match(human_rows$`DO term ID associated with human gene`, DO_association_jt_lk$DO_term_ID_associated_with_human_gene)],
  percent_target_human_gene_identical_query = human_rows$`%id. target Human gene identical to query gene`
))


#vervet_amg
vervet_rows <- bespokeTask_hml[!is.na(bespokeTask_hml$`Vervet-AGM gene stable ID`), ] #store only unique vervet gene stable ids to filter out missing values
vervet_rows <- vervet_rows[!duplicated(vervet_rows[, c("Gene stable ID", "Vervet-AGM gene stable ID")]), ] #removes duplicates
append_rows("vervet_amg", data.frame(
  mouse_pk = vervet_rows$mouse_pk,
  last_common_ancestor_pk = vervet_rows$ancestry_pk,
  vervet_amg_gene_stable_id_pk = pk_for(vervet_amg_gene_stable_id_lk, vervet_rows$`Vervet-AGM gene stable ID`),
  vervet_amg_gene_name = pk_for(vervet_amg_gene_name_lk, vervet_rows$`Vervet-AGM gene name`),
  percent_target_vervet_amg_gene_identical_query = vervet_rows$`%id. target Vervet-AGM gene identical to query gene`
))


#species_homology
  #nothing to populate as this infrastructure is purposefully left blank for collaborator to fill in with more data in this format for other species in the future to map homologies

#lacZ	
lacz_in <- data.frame(
  analysisID = analysis_csvs$analysis_id #set up data frame for all lacz analysis id values
)

for (col in lacz_cols) {
  lacz_in[[col]] <- pk_for(lacz_status_lk, analysis_csvs[[col]]) #connect status primary key for each value held in each lacz column
}
append_rows("lacZ", lacz_in) #add data using the primary keys into SQL database


#parameter_group
  #each group is defined by a rule: a word pattern in the parameter name (naming similarity) and/or a procedure code inside the parameter ID (test similarity), e.g. IMPC_OFD_022_001 -> OFD = Open Field
group_rules <- data.frame(
  group_name = c("Weight", "Images", "Brain", "Heart", "Eye", "Behaviour", "Glands"),
  group_description = c(
    "Parameter name contains 'weight' (body, organ and weight-normalised measurements)",
    "Parameter name contains 'image' (X-ray, LacZ, ophthalmoscopy, waveform and other images)",
    "Parameter name contains 'brain' (brain, forebrain, midbrain, hindbrain, brainstem)",
    "Heart or cardiac in the name, or ECG / Echo / Heart Weight procedures",
    "Eye structure words in the name, or Eye Morphology procedure",
    "Open field, light-dark, startle, fear conditioning, Y-maze and formalin procedures or matching names",
    "Parameter name contains 'gland' or names a gland (thyroid, adrenal, pituitary, pancreas, salivary, mammary, prostate, Harderian)"
  ),
  name_pattern = c(
    "weight",
    "image",
    "brain",
    "heart|cardiac",
    "\\beye\\b|retina|lens|cornea|ophthalm",
    "open field|light.?dark|startle|fear|y.?maze|rears|holepoke",
    "gland|thyroid|adrenal|pituitar|pancrea|salivary|mammary|prostate|harderian"
  ),
  code_pattern = c(NA, NA, NA, "^(ECG|ECH|HWT)$", "^EYE$", "^(OFD|LDT|ACS|FEA|YMZ|FOR)$", NA) #NA = group is by name only
)

append_rows("parameter_group", group_rules[, c("group_name", "group_description")]) #only the SQL columns go in, the patterns are just for R
parameter_group_lk <- dbReadTable(con, "parameter_group") #pk in column 1, group_name in column 2 so pk_for works



#########################################################################################################################################
# 7. Populate LAYER 4 tables
#########################################################################################################################################

#parameter_group_member
  #list every parameter ID once with its name, taking them from both the parameter description file and the analysis file
all_params <- rbind(
  data.frame(parameter_id = impc_parameter$parameterId, parameter_name = impc_parameter$name),
  data.frame(parameter_id = analysis_csvs$parameter_id, parameter_name = analysis_csvs$parameter_name)
)
all_params <- all_params[!is.na(all_params$parameter_id) & !duplicated(all_params$parameter_id), ] #one row per parameter ID excluding NA and duplicates

  #pull the 3 letter procedure code out of the ID, e.g. "IMPC_OFD_022_001" -> "OFD", IDs without this layout get NA
id_pattern <- "^.*_([A-Z]{3})_[0-9]+_[0-9]+$"
all_params$code <- ifelse(grepl(id_pattern, all_params$parameter_id),
                          sub(id_pattern, "\\1", all_params$parameter_id), NA)

  #go through each group rule and collect the parameters that match it
members <- data.frame()
for (i in seq_len(nrow(group_rules))) {
  rule <- group_rules[i, ]
  hit <- grepl(rule$name_pattern, all_params$parameter_name, ignore.case = TRUE) #matches on the name
  if (!is.na(rule$code_pattern)) {
    hit <- hit | grepl(rule$code_pattern, all_params$code) #or matches on the procedure code
  }
  members <- rbind(members, data.frame(group_name = rule$group_name,
                                       parameter_id = all_params$parameter_id[hit]))
}

append_rows("parameter_group_member", data.frame(
  parameter_group_pk = pk_for(parameter_group_lk, members$group_name),
  parameter_ID_pk = pk_for(parameterID_jt_lk, members$parameter_id)
))



#########################################################################################################################################
# 8. MySQL disconnect
#########################################################################################################################################


dbDisconnect(con) #disconnect from MySQL



