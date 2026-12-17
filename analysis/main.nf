// Exercise: compare BRCA against LUAD, then add LUSC with a channel.
// Run Nextflow from analysis/, with the data in ../data/.
// Choose either the R scripts or the Python scripts for both steps.
// The template is commented out: uncomment and complete each section.
// Use the cohort and gene arguments from Exercise 1, plus the new --data option.

//params.cohort = 'BRCA'
params.cohorts = 'BRCA,LUSC'
params.genes  = 'KRAS PIK3CA'
params.data   = '../data'
params.md5file = '../data/md5sums.txt'

process DOWNLOAD{
    publishDir params.data, mode: 'copy'

    input:
    val filename
    val url
    val md5

    output:
    path filename

    script:
    """
    curl -fL --retry 3 -o '${filename}' '${url}'
    echo '${md5}  ${filename}' | md5sum -c -
    """
}

process COMPARE_DEPENDENCY {
    tag "$cohort"

    cpus 2

    publishDir 'results', mode: 'copy'

    input:
    val cohort
    path model
    path gene_effect
    path compare_py
    
    output:
    tuple val(cohort), path("compare_dependency-${cohort}.tsv")

    script:
    """
    python ${compare_py} --workers ${task.cpus} --cohort ${cohort} --data . ${params.genes}
    # 3
    #exit 1
    """
}

process PLOT_DEPENDENCY {
    tag "$cohort"

    publishDir 'results', mode: 'copy'

    input:
    tuple val(cohort), path(table)
    path plot_py

    output:
    path "plot_dependency-${cohort}.pdf"

    script:
    """
    python ${plot_py} --cohort ${cohort}
    """
}

workflow {
    filenames = channel.of('Model.csv', 'CRISPRGeneEffect.csv')
    urls = channel.of('https://ndownloader.figshare.com/files/51065297', 'https://ndownloader.figshare.com/files/51064667')
    md5s = channel.of('675210d17675f3517b0ce39a3c274f16', '6edf7ade09b9b34199210b559d4745d3')

    DOWNLOAD(filenames, urls, md5s)

    model       = file("${params.data}/Model.csv")
    gene_effect = file("${params.data}/CRISPRGeneEffect.csv")
    compare_py  = file("./compare_dependency.py")
    plot_py     = file("./plot_dependency.py")

    //COMPARE_DEPENDENCY(params.cohort, model, gene_effect, compare_py)
    //PLOT_DEPENDENCY(params.cohort, COMPARE_DEPENDENCY.out, plot_py)

    // 4
    // channel.of(['BRCA', 'LUSC']) treats the whole list as one value, so it emits a single item: "[BRCA, LUSC]"
    cohorts = channel.fromList(params.cohorts.tokenize(','))

    COMPARE_DEPENDENCY(cohorts, model, gene_effect, compare_py)
    //PLOT_DEPENDENCY(COMPARE_DEPENDENCY.out[0], COMPARE_DEPENDENCY.out[1], plot_py)
    PLOT_DEPENDENCY(COMPARE_DEPENDENCY.out, plot_py)
}
