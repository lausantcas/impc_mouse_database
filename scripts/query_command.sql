/* Query command for collaborator
 * 
 * This command should query all the information on their genotypes of interest that were provided in the group11_query_genes.csv file.
 * 
 * The query does the following:
 * 1. what parameters and parameter groups were used, with the p-value, and the procedure they belong to
 * 2. whether if the query mouse genotype is linked to disease
 * 3. what procedure do the parameters belong to,
 * 4. how does the genotypes relate to the bespoke task (human and vervet homologs, ancestor, homology type)
 * 
 */



use database11;

#Query command for phenotyping results (parameters, groupingd, p-values & procedures)
# -> query operates at the assay level to show one row per phenotyping measurement
select distinct #returns unique rows from the selected columns from their respective tables
    mg.mouse_gene_name_symbol as gene_symbol,
    mgi.mgi_mouse as mgi_id,
    al.allele_symbol,
    st.strain_name,
    ls.mouse_life_stage,
    a.analysisID,
    p.parameterID,
    a.parameter_name,
    pg.group_name as parameter_group,
    proc.name as procedure_name,
    a.p_value
from analysis_table a #where the query starts from as it is intended to start from p-values
join mouse_gene_jt mg on a.mouse_gene_symbol_pk = mg.mouse_gene_pk #translates back the foreign keys for mouse genes in analysis_table to genes
left join MGI_mouse_jt mgi on a.gene_accession_ID_MGI_pk = mgi.mgi_mouse_pk #left join to keep phenotyping test even if this JOIN returns as NULL
left join allele_symbol al on a.allele_symbol_pk = al.allele_symbol_pk #left join swaps back the foreign keys held to actual values from their respective table
left join strain_name st on a.strain_name_pk = st.strain_name_pk
left join mouse_life_stage ls on a.mouse_life_stage_pk = ls.mouse_life_stage_pk
left join parameterID_jt p on a.parameter_ID_pk = p.parameter_ID_pk
left join parameter_group_member pgm on p.parameter_ID_pk = pgm.parameter_ID_pk #bridges back to many-to-many to retrieve back the group names per parameter without losing parameters not assigned to a group
left join parameter_group pg on pgm.parameter_group_pk = pg.parameter_group_pk
left join IMPC_parameter_description pd on p.parameter_ID_pk = pd.parameter_ID_pk
left join IMPC_procedure proc on pd.impcParameterOrigId = proc.impcParameterOrigId #links each parameter_ID_pk to parameter description and then joins to impcParameterOrigId to retrieve procedure
where mg.mouse_gene_name_symbol in ('Cog2', 'Myof', 'Lpcat2b', 'Ifng', 'Tspyl2') #selects and constrains to the genes of interset to query -> change these to the name of other genes to alter query command in the future 
order by mg.mouse_gene_name_symbol, a.p_value asc; #outputs in alphabetical order of genes then within that, the order of the p_value ascending so the most stat significant phenotypes are first


#Query command for disease links and homology task:
# -> query operates are the gene level to show one row per disease or cross-species ortholog link
select distinct
    mg.mouse_gene_name_symbol as mouse_gene,
    mgi.mgi_mouse as mgi_id,
    mgs.gene_stable_id as mouse_ensembl_id,
    do_t.DO_term_ID_associated_with_human_gene as disease_do_id,
    do_t.DO_term_name_associated_with_human_gene as disease_term,
    hgs.human_gene_symbol,
    hgnc.HGNC_ID_human as human_hgnc_id,
    ht_h.homology_type as human_homology_type,
    lca_h.last_common_ancestor as human_lca,
    h.percent_target_human_gene_identical_query as human_pct_identity,
    vgs.vervet_agm_gene_stable_id as vervet_ensembl_id,
    ht_v.homology_type as vervet_homology_type,
    v.percent_target_vervet_agm_gene_identical_query as vervet_pct_identity,
    sh.species_name as extra_species,
    sh.species_gene_stable_ID as extra_species_gene_id,
    sh.percent_target_gene_identical_query as extra_species_pct_identity
from mouse m #starts from mouse instead here to query from gene level rather than assay level
join mouse_gene_jt mg on m.mouse_gene_pk = mg.mouse_gene_pk
left join MGI_mouse_jt mgi on m.mgi_mouse_pk = mgi.mgi_mouse_pk
left join mouse_gene_stable_id mgs on m.mouse_gene_stable_pk = mgs.mouse_gene_stable_pk
left join mouse_genotype_ID_x_DO mdo on m.mgi_mouse_pk = mdo.mgi_mouse_pk
left join human h on m.mouse_pk = h.mouse_pk
left join DO_association_jt do_t on (mdo.DO_association_pk = do_t.DO_association_pk or h.DO_association_pk = do_t.DO_association_pk)
left join human_gene_symbol hgs on h.human_gene_symbol_pk = hgs.human_gene_symbol_pk
left join HGNC_ID_human hgnc on h.HGNC_ID_human_pk = hgnc.HGNC_ID_human_pk
left join last_ancestor_jt la_h on h.last_common_ancestor_pk = la_h.last_ancestor_jt_pk
left join homology_type ht_h on la_h.human_homology_type = ht_h.homology_type_pk
left join last_common_ancestor lca_h on la_h.last_common_ancestor_with_human = lca_h.last_common_ancestor_pk
left join vervet_agm v on m.mouse_pk = v.mouse_pk
left join vervet_agm_gene_stable_id vgs on v.vervet_agm_gene_stable_id_pk = vgs.vervet_agm_gene_stable_id_pk
left join last_ancestor_jt la_v on v.last_common_ancestor_pk = la_v.last_ancestor_jt_pk
left join homology_type ht_v on la_v.vervet_agm_homology_type = ht_v.homology_type_pk
left join species_homology sh on m.mouse_pk = sh.mouse_pk
where mg.mouse_gene_name_symbol in ('Cog2', 'Myof', 'Lpcat2b', 'Ifng', 'Tspyl2') #selects and constrains to the genes of interset to query -> change these to the name of other genes to alter query command in the future 
order by mg.mouse_gene_name_symbol; #will show query of the five target genes in alphabetical order 


