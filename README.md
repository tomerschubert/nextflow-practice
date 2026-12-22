# nextflow-practice

Learning Nextflow and nf-core on a real yeast heat shock RNA-seq dataset, and checking the results against my own Snakemake pipeline ([yeast-rnaseq](https://github.com/tomerschubert/yeast-rnaseq)).

## What's here

| File | What it is |
|---|---|
| `main.nf` | My own small Nextflow pipeline: FastQC, fastp, and a read count on the trimmed reads |
| `yeast/samplesheet.csv` | nf-core samplesheet for the 4 samples (control A/B, heat shock A/B) |
| `yeast/local.config` | Caps each job at 4 CPUs / 7 GB / 6 h so nf-core fits on a 16 GB laptop |

## Data

ENA project PRJNA994119, *S. cerevisiae*, 50 bp single-end Illumina reads.

| Sample | Run |
|---|---|
| control_A | SRR25248677 |
| control_B | SRR25248676 |
| heatshock_A | SRR25248679 |
| heatshock_B | SRR25248678 |

Reference: Ensembl release 116, genome `Saccharomyces_cerevisiae.R64-1-1.dna.toplevel.fa.gz` and annotation `Saccharomyces_cerevisiae.R64-1-1.63.gtf.gz` (not in the repo).

## 1. My own pipeline (`main.nf`)

    nextflow run main.nf

Processes `FASTQC`, `FASTP` and `COUNT_READS`. The fastp output channel (`FASTP.out.reads`) feeds `COUNT_READS`, so the count is taken after trimming. Raw read counts matched my Snakemake pipeline exactly.

## 2. nf-core/rnaseq on my samples

Run from `yeast/` with nf-core/rnaseq 3.28.0 and Docker:

    nextflow run nf-core/rnaseq -r 3.28.0 -profile docker -c local.config \
      --input samplesheet.csv --outdir results \
      --fasta ref/Saccharomyces_cerevisiae.R64-1-1.dna.toplevel.fa.gz \
      --gtf ref/Saccharomyces_cerevisiae.R64-1-1.63.gtf.gz \
      --trimmer fastp --skip_alignment --pseudo_aligner salmon

The options make nf-core run the same steps as my Snakemake pipeline (FastQC, fastp, salmon, MultiQC) and skip STAR genome alignment and its QC tools. Result: 45 jobs, 17 minutes on a MacBook Air.

## Results: two pipelines, same answer

Strandedness (samplesheet set to `auto`): salmon inferred **SR** (reverse stranded), the same as in my Snakemake run.

HSP12 (heat shock protein 12), TPM:

| Pipeline | Control A | Control B | Heat A | Heat B | Fold change |
|---|---|---|---|---|---|
| Snakemake | 178 | 215 | 10,716 | 10,921 | 54.8x |
| nf-core/rnaseq | 187 | 226 | 11,057 | 11,207 | 53.6x |

nf-core values are about 4 to 5% higher in every sample. The likely reason is the reference: Snakemake used the NCBI protein-coding (CDS) file, while nf-core builds its transcript set from the Ensembl genome and GTF, which also includes non-coding RNAs. TPM is a share of the total, so a different gene list shifts every value slightly. Trimming settings and salmon versions also differ. The fold change, which is the biological result, is almost identical.

## Snakemake vs Nextflow, from using both

| | Snakemake | Nextflow / nf-core |
|---|---|---|
| Thinks in | files: rules say which output comes from which input | channels: data flows between processes |
| Rerun after a change | reruns rules whose inputs changed | `-resume` reuses cached jobs |
| Software | conda envs | containers (Docker) per process |
| Ready-made pipelines | some | nf-core: tested, community-maintained |
| Disk cost | small | big: `work/` folders and Docker images |

## Disk space

nf-core/rnaseq's Docker images took about 27 GB and the run's `work/` folder 2.8 GB, while the results were 19 MB. After checking the results:

    nextflow clean -f        # delete the last run's work folders
    docker image prune -a    # delete all unused Docker images
