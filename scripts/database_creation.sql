/* Contents of this script:
 * 1. Creation of database
 * 2. Creation of layer 0 parent tables
 *  	mouse_gene_jt
 * 3. Creation of layer 1 tables
 * 		DO_association_jt
 * 		collaborator_query_gene
 * 		last_common_ancestor
 * 		homology_type
 * 		MGI_mouse_jt
 * 		mouse_gene_stable_id
 * 		parameterID_jt
 * 		mouse_life_stage
 * 		allele_symbol
 * 		strain_name
 * 		impcParameter_jt
 * 4. Creation of layer 2 tables
 * 		human_gene_stable_ID
 * 		mouse_genotype_ID_x_DO
 * 		HGNC_ID_human
 * 		human_gene_name
 * 		human_gene_symbol
 * 		vervet_agm_gene_name
 * 		vervet_agm_gene_stable_id
 * 		last_ancestor_jt
 * 		mouse
 * 		lacZ_status
 * 		analysis_table
 * 		IMPC_procedure
 * 		IMPC_parameter_description
 * 5. Creation of layer 3 tables
 * 		human
 * 		vervet_agm
 * 		species_homology
 * 		lacZ	
 * 		parameter_group
 * 6. Creation of layer 4 tables
 * 		parameter_group_member
 * 
 * 
 * NOTE: 	everything has been created in this order and layers to ensure
 * 			that all parent tables are created prior to child tables as otherwise
 * 			foreign keys would generate errors as the table they point to must already exist
 */

#########################################################################################################################################
#1. Creation of database
#########################################################################################################################################

drop database if exists database11; #
create database if not exists database11;
use database11; #uses the database for the creation of the tables


#########################################################################################################################################
#2. Layer 0 table
#########################################################################################################################################

#	mouse_gene_jt
create table if not exists mouse_gene_jt (
	mouse_gene_pk INTEGER not null auto_increment unique,
	mouse_gene_name_symbol VARCHAR(16) not null unique, #max value from bespokeTask_hml for a mouse gene
	primary KEY(mouse_gene_pk)
);


#########################################################################################################################################
#3. Layer 1 tables
#########################################################################################################################################

#DO_association_jt
create table if not exists DO_association_jt (
	DO_association_pk INTEGER not null auto_increment unique,
	DO_term_name_associated_with_human_gene VARCHAR(255) not null,
	DO_term_ID_associated_with_human_gene VARCHAR(32) not null unique,
	primary key(DO_association_pk)
);

#collaborator_query_gene
create table if not exists collaborator_query_gene (
	query_gene_pk INTEGER not null auto_increment unique,
	collab_query_gene VARCHAR(16) not null unique,
	mouse_gene_pk INTEGER not null,
	primary key (query_gene_pk),
	foreign key(mouse_gene_pk) references mouse_gene_jt(mouse_gene_pk)
);

#last_common_ancestor
create table if not exists last_common_ancestor (
	last_common_ancestor_pk INTEGER not null auto_increment unique,
	last_common_ancestor VARCHAR(50) unique,
	primary key(last_common_ancestor_pk)
);

#homology_type
create table if not exists homology_type (
	homology_type_pk INTEGER not null auto_increment unique,
	homology_type VARCHAR(50) unique,
	primary key(homology_type_pk)
);

#MGI_mouse_jt
create table if not exists MGI_mouse_jt (
	mgi_mouse_pk INTEGER not null auto_increment unique,
	mgi_mouse VARCHAR(11) unique not null, #max value taken from SOP
	mouse_gene_pk INTEGER not null,
	primary key(mgi_mouse_pk),
	foreign key(mouse_gene_pk) references mouse_gene_jt(mouse_gene_pk)
);

#mouse_gene_stable_id
create table if not exists mouse_gene_stable_id (
	mouse_gene_stable_pk INTEGER not null auto_increment unique,
	gene_stable_id VARCHAR(18) not null unique, #standard max value for non-human gene stable IDs
	primary key(mouse_gene_stable_pk)
);

#parameterID_jt
create table if not exists parameterID_jt (
	parameter_ID_pk INTEGER not null auto_increment unique,
	parameterID VARCHAR(20) not null unique, #max value taken from SOP
	primary key(parameter_ID_pk)
);

#mouse_life_stage
create table if not exists mouse_life_stage (
	mouse_life_stage_pk INTEGER not null auto_increment unique,
	mouse_life_stage VARCHAR(17) not null unique, #max value taken from SOP
	primary key(mouse_life_stage_pk)
);

#allele_symbol
create table if not exists allele_symbol (
	allele_symbol_pk INTEGER not null auto_increment unique,
	allele_symbol VARCHAR(35) not null unique, #max value taken from SOP
	primary key(allele_symbol_pk)
);

#strain_name
create table if not exists strain_name (
	strain_name_pk INTEGER not null auto_increment unique,
	strain_name VARCHAR(30) not null unique, #max value from overall dataset provided, not SOP as other txt files had larger valid values present
	primary key(strain_name_pk)
);

#impcParameter_jt
create table if not exists impcParameter_jt (
	impcParameter_pk INTEGER not null auto_increment unique,
	impcParameterOrigId INTEGER not null unique, 
	primary key(impcParameter_pk)
);


#########################################################################################################################################
#4. Creation of layer 2 tables
#########################################################################################################################################

#human_gene_stable_ID
create table if not exists human_gene_stable_ID (
	human_gene_stable_ID_pk INTEGER not null auto_increment unique,
	human_gene_stable_ID VARCHAR(15) not null unique, #standard max value for human gene stable IDs
	primary key(human_gene_stable_ID_pk)
);

#mouse_genotype_ID_x_DO
create table if not exists mouse_genotype_ID_x_DO (
	ID_x_DO_pk INTEGER not null auto_increment unique,
	DO_association_pk INTEGER not null,
	mgi_mouse_pk INTEGER, #nullable due to presence of NA values in dataset
	primary key(ID_x_DO_pk),
	foreign key(DO_association_pk) references DO_association_jt(DO_association_pk),
	foreign key(mgi_mouse_pk) references mgi_mouse_jt(mgi_mouse_pk)
);

#HGNC_ID_human
create table if not exists HGNC_ID_human (
	HGNC_ID_human_pk INTEGER not null auto_increment unique,
	HGNC_ID_human VARCHAR(20) not null unique,
	primary key(HGNC_ID_human_pk)
);

#human_gene_name
create table if not exists human_gene_name (
	human_gene_name_pk INTEGER not null auto_increment unique,
	human_gene_name VARCHAR(255) not null unique,
	primary key (human_gene_name_pk)
);

#human_gene_symbol
create table if not exists human_gene_symbol (
	human_gene_symbol_pk INTEGER not null auto_increment unique,
	human_gene_symbol VARCHAR(13) not null unique, #max value taken from SOP
	primary key(human_gene_symbol_pk)
);

#vervet_agm_gene_name
create table if not exists vervet_agm_gene_name (
	vervet_agm_gene_name_pk INTEGER not null auto_increment unique,
	vervet_agm_gene_name VARCHAR(255) not null unique,
	primary key(vervet_agm_gene_name_pk)
);

#vervet_agm_gene_stable_id
create table if not exists vervet_agm_gene_stable_id (
	vervet_agm_gene_stable_id_pk INTEGER not null auto_increment unique,
	vervet_agm_gene_stable_id VARCHAR(18) not null unique, #standard max value for non-human gene stable IDs
	primary key(vervet_agm_gene_stable_id_pk)
);

#last_ancestor_jt
create table if not exists last_ancestor_jt (
	last_ancestor_jt_pk INTEGER not null auto_increment unique,
	last_common_ancestor_with_human INTEGER,
	last_common_ancestor_with_vervet_agm INTEGER,
	human_homology_type INTEGER,
	vervet_agm_homology_type INTEGER,
	primary key(last_ancestor_jt_pk),
	foreign key(last_common_ancestor_with_human) references last_common_ancestor(last_common_ancestor_pk),
	foreign key(last_common_ancestor_with_vervet_agm) references last_common_ancestor(last_common_ancestor_pk),
	foreign key(human_homology_type) references homology_type(homology_type_pk),
	foreign key(vervet_agm_homology_type) references homology_type(homology_type_pk)
);

#mouse
create table if not exists mouse (
	mouse_pk INTEGER not null auto_increment unique,
	mouse_gene_pk INTEGER, #not every gene has an MGI and vice versa so has to be nullable
	mgi_mouse_pk INTEGER,
	mouse_gene_stable_pk INTEGER,
	primary key(mouse_pk),
	foreign key(mouse_gene_pk) references mouse_gene_jt(mouse_gene_pk),
	foreign key(mgi_mouse_pk) references MGI_mouse_jt(mgi_mouse_pk),
	foreign key(mouse_gene_stable_pk) references mouse_gene_stable_id(mouse_gene_stable_pk)
);

#lacZ_status
create table if not exists lacZ_status (
	lacZ_status_pk INTEGER not null auto_increment unique,
	lacZ_status VARCHAR(20) not null unique, #max value from data and SOP
	primary key (lacZ_status_pk)
);

#analysis_table
create table if not exists analysis_table (
	analysisID VARCHAR(15) not null unique, #max value taken from SOP
	parameter_ID_pk INTEGER,
	mouse_gene_symbol_pk INTEGER not null,
	gene_accession_ID_MGI_pk INTEGER not null,
	allele_symbol_pk INTEGER,
	strain_name_pk INTEGER,
	p_value FLOAT, #nullable due to NAs in the dataset
	parameter_name VARCHAR(200), #max value taken from SOP
	mouse_life_stage_pk INTEGER,
	primary key(analysisID),
	foreign key(parameter_ID_pk) references parameterID_jt(parameter_ID_pk),
	foreign key(mouse_gene_symbol_pk) references mouse_gene_jt(mouse_gene_pk),
	foreign key(gene_accession_ID_MGI_pk) references MGI_mouse_jt(mgi_mouse_pk),
	foreign key(allele_symbol_pk) references allele_symbol(allele_symbol_pk),
	foreign key(strain_name_pk) references strain_name(strain_name_pk),
	foreign key(mouse_life_stage_pk) references mouse_life_stage(mouse_life_stage_pk),
	constraint check_Pvalue check (p_value >= 0 and p_value <= 1) #limits p_value to betwen 0 and 1 (inclusive)
);

#IMPC_procedure
create table if not exists IMPC_procedure (
	IMPC_procedure_pk INTEGER not null auto_increment unique,
	name VARCHAR(255) not null,
	description TEXT,
	isMandatory BOOLEAN not null,
	impcParameterOrigId INTEGER,
	primary key(IMPC_procedure_pk) , 
	foreign key(impcParameterOrigId) references impcParameter_jt(impcParameter_pk)
);

#IMPC_parameter_description
create table if not exists IMPC_parameter_description (
	IMPC_par_desc_pk INTEGER not null auto_increment unique,
	parameter_ID_pk INTEGER not null,
	name VARCHAR(255) not null,
	description TEXT,
	impcParameterOrigId INTEGER,
	primary key(IMPC_par_desc_pk),
	foreign key(parameter_ID_pk) references parameterID_jt(parameter_ID_pk),
	foreign key(impcParameterOrigId) references impcParameter_jt(impcParameter_pk)
);


#########################################################################################################################################
#5. Creation of layer 3 tables
#########################################################################################################################################

#human
create table if not exists human (
	human_pk INTEGER not null auto_increment unique,
	mouse_pk INTEGER not null,
	last_common_ancestor_pk INTEGER,
	human_gene_symbol_pk INTEGER,
	human_gene_name INTEGER,
	HGNC_ID_human_pk INTEGER,
	human_gene_stable_ID_pk INTEGER,
	DO_association_pk INTEGER,
	percent_target_human_gene_identical_query FLOAT,
	primary key(human_pk),
	foreign key(mouse_pk) references mouse(mouse_pk),
	foreign key(last_common_ancestor_pk) references last_ancestor_jt(last_ancestor_jt_pk),
	foreign key(human_gene_symbol_pk) references human_gene_symbol(human_gene_symbol_pk),
	foreign key(human_gene_name) references human_gene_name(human_gene_name_pk),
	foreign key(HGNC_ID_human_pk) references HGNC_ID_human(HGNC_ID_human_pk),
	foreign key(human_gene_stable_ID_pk) references human_gene_stable_ID(human_gene_stable_ID_pk),
	foreign key(DO_association_pk) references DO_association_jt(DO_association_pk)
);

#vervet_agm
create table if not exists vervet_agm (
	vervet_agm_pk INTEGER not null auto_increment unique,
	mouse_pk INTEGER not null,
	last_common_ancestor_pk INTEGER,
	vervet_agm_gene_stable_id_pk INTEGER,
	vervet_agm_gene_name INTEGER,
	percent_target_vervet_agm_gene_identical_query FLOAT,
	primary key(vervet_agm_pk),
	foreign key(mouse_pk) references mouse(mouse_pk),
	foreign key(last_common_ancestor_pk) references last_ancestor_jt(last_ancestor_jt_pk),
	foreign key(vervet_agm_gene_stable_id_pk) references vervet_agm_gene_stable_id(vervet_agm_gene_stable_id_pk),
	foreign key(vervet_agm_gene_name) references vervet_agm_gene_name(vervet_agm_gene_name_pk)
);

#species_homology
#	-> this table allows for space for collaborator to add the bespoke task homology data for other species 
create table if not exists species_homology (
	species_homology_pk INTEGER not null auto_increment unique,
	mouse_pk INTEGER not null,
	last_common_ancestor_pk INTEGER,
	homology_type_pk INTEGER not null,
	species_name VARCHAR(100) not null unique,
	species_gene_stable_ID VARCHAR(18) not null unique, #max is 18 as is standard for non-human gene stable IDs
	species_gene_name VARCHAR(255), #nullable for collaborator to fill in
	percent_target_gene_identical_query FLOAT,
	primary key(species_homology_pk),
	foreign key(mouse_pk) references mouse(mouse_pk),
	foreign key(last_common_ancestor_pk) references last_ancestor_jt(last_ancestor_jt_pk),
	foreign key(homology_type_pk) references homology_type(homology_type_pk)
);

#lacZ
create table if not exists lacZ (
	lacZ_pk INTEGER not null auto_increment unique, #chose to not use analysis ID as primary key here for a more robust database and for scalability
	analysisID VARCHAR(15) not null unique, #max value taken from SOP -> this also maps 1-to-1 to analysis_table
	lacz_blood INTEGER, #nullable due to NAs in the dataset
	lacz_brain INTEGER, #nullable due to NAs in the dataset
	lacz_colon INTEGER, #nullable due to NAs in the dataset
	lacz_eye INTEGER, #nullable due to NAs in the dataset
	lacz_heart INTEGER, #nullable due to NAs in the dataset
	lacz_kidney INTEGER, #nullable due to NAs in the dataset
	lacz_liver INTEGER, #nullable due to NAs in the dataset
	lacz_lung INTEGER, #nullable due to NAs in the dataset
	lacz_skeletal_muscle INTEGER, #nullable due to NAs in the dataset
	lacz_skin INTEGER, #nullable due to NAs in the dataset
	lacz_vascular_system INTEGER, #nullable due to NAs in the dataset
	primary key(lacZ_pk),
	foreign key(analysisID) references analysis_table(analysisID),
	foreign key(lacz_blood) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_brain) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_colon) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_eye) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_heart) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_kidney) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_liver) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_lung) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_skeletal_muscle) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_skin) references lacZ_status(lacZ_status_pk),
	foreign key(lacz_vascular_system) references lacZ_status(lacZ_status_pk)
);

#parameter_group
#	-> one row per group; which parameters belong to it is held in parameter_group_member
create table if not exists parameter_group (
	parameter_group_pk INTEGER not null auto_increment unique,
	group_name VARCHAR(100) not null unique,
	group_description VARCHAR(255), #how the group was defined (naming and/or test similarity)
	primary key(parameter_group_pk)
);


#########################################################################################################################################
#6. Creation of layer 4 tables
#########################################################################################################################################

#parameter_group_member
#	-> many-to-many: a group has many parameters, and a parameter can sit in more than one group (e.g. "Heart weight" is in Weight and Heart)
create table if not exists parameter_group_member (
	group_member_pk INTEGER not null auto_increment unique,
	parameter_group_pk INTEGER not null,
	parameter_ID_pk INTEGER not null,
	primary key(group_member_pk),
	unique(parameter_group_pk, parameter_ID_pk), #stops the same parameter being added to the same group twice
	foreign key(parameter_group_pk) references parameter_group(parameter_group_pk),
	foreign key(parameter_ID_pk) references parameterID_jt(parameter_ID_pk)
);






















