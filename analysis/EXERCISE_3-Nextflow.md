# Exercise 3 — Nextflow

Implement the pipeline from [Exercise 2](EXERCISE_2-Workflows.md) again, this
time with [Nextflow](https://www.nextflow.io/docs/latest/). Start by completing
the supplied [main.nf](main.nf), which is a commented template with no
processes defined yet. Begin with BRCA versus the LUAD baseline for KRAS and
PIK3CA and the outputs `compare_dependency-BRCA.tsv` and
`plot_dependency-BRCA.pdf`. Use the same R or Python scripts as before. Start
with the comparison script's own `--workers 1` option from Exercise 1, and add
parallel fits in Task 4.

Run Nextflow from `analysis/`. For the initial tasks, download and verify the
two inputs as described in the [main README](../README.md). Task 5 brings
downloading into the workflow itself.

Snakemake and Nextflow describe the same dependencies in different ways.
Snakemake starts from the files you request and works backwards through rules
that produce them. Nextflow starts from inputs and pushes them forwards through
**processes** connected by **channels**. Keep this difference in mind while you
work through the tasks.

1. **Connect the scripts.** Nextflow runs every task in its own directory
   below `work/`, and links the declared inputs into it. The relative path
   `../data` used by the comparison script does not exist there. Add a
   `--data` option to your comparison script, with `../data` as the default,
   and use it for both CSV files. Check that the script still runs from
   `analysis/` without the option.

   Then complete `main.nf`. Define a process `COMPARE_DEPENDENCY` that takes the
   cohort as a `val` input, and `Model.csv`, `CRISPRGeneEffect.csv`, and the
   comparison script as `path` inputs. It should produce
   `compare_dependency-BRCA.tsv`. Define a process `PLOT_DEPENDENCY` that takes
   the cohort, that table, and the plotting script and produces
   `plot_dependency-BRCA.pdf`.
   Pass cohort `BRCA`, the genes `KRAS PIK3CA`, and `--data .` to the
   comparison script. Use `params.cohort` and `params.genes` rather than
   hard-coding them. In the `workflow` block, create the input files with
   `file()` and pass the output of the first process to the second. Keep
   `publishDir 'results', mode: 'copy'` in both processes so that the
   outputs appear in `analysis/results/`.
2. **Run, rerun, and resume.** Move the manually generated table and PDF aside.
   Run the workflow with `nextflow run main.nf`, then run the same command
   again. Notice that everything runs a second time. Now run it with
   `nextflow run main.nf -resume` and confirm that both tasks are reported as
   cached.

   **Look inside a task.** The short hash in the log, such as `[3f/a1b2c3]`,
   is the start of a task directory in `work/`. Open the directory of the
   comparison task and inspect `.command.sh`, `.command.log`, `.exitcode`,
   and the input files. Why are the CSVs symbolic links? Why is `--data .`
   correct inside the task directory? Use `nextflow log` to list your previous
   runs, and `nextflow log <run name> -f name,hash,status,workdir` to find the
   task directories for one run.

   Snakemake decides what to rerun by comparing file modification times.
   Nextflow decides by comparing a hash of each task's inputs and script. You
   can override parameters on the command line, for example
   `--cohort LUSC`. Without `-resume`, Nextflow ignores the cache.
3. **Explore dependencies.** Use `-resume` for each step. Change the plotting
   script: only plotting should run. Change the comparison script: both steps
   should run. Run with `--genes KRAS` and explain what reruns and why. Why does
   plotting rerun after the comparison script changes, even when the table's
   contents are identical? Look up the `cache` directive and its `'deep'`
   mode.

   **Failure and recovery.** Temporarily make the comparison command exit
   with a nonzero status. Run the workflow and read the error report. It shows
   the command, its exit status, its output, and the task directory. Confirm
   that plotting does not start. Restore the command and use `-resume`. Then
   look up `errorStrategy` and `maxRetries`. When would retrying a failed task
   help, and when would it only hide a problem?
4. **Run two contrasts with a channel.** Replace `params.cohort` with
   `params.cohorts = 'BRCA,LUSC'`. Create a channel with
   `channel.fromList(params.cohorts.tokenize(','))` and pass it to the
   comparison process. Use `.view()` to print the contents of each channel
   while you work. Compare `channel.of(...)` with `channel.fromList(...)` for
   this list. What happens if you choose the wrong one?

   Let the comparison emit `tuple val(cohort), path("compare_dependency-${cohort}.tsv")`.
   Change the plotting input to the same tuple so that each table stays paired
   with its cohort. Add `tag "$cohort"` to both processes and see how it
   changes the log. Give the comparison process `cpus 2` and pass
   `--workers ${task.cpus}`. How many comparison tasks run at the same time
   on your machine? How does this channel compare with wildcards and
   `expand()` in Exercise 2? Run with `--cohorts BRCA` and explain which tasks
   are cached.
5. **Add downloading as a process.** Write a `DOWNLOAD` process that takes a
   tuple of filename and URL, using the URLs in `data/Makefile`. Feed it a
   channel with one tuple per file. Use the same `curl` options as the
   Makefile. Pass `../data/md5sums.txt` as a `path` input, and check only the
   downloaded file against it, for example with
   `grep " ${name}\$" md5sums.txt | md5sum --check -`. A failed check must fail
   the task. Use the outputs of `DOWNLOAD` as the CSV inputs of the comparison.
   One way is `.filter { f -> f.name == 'Model.csv' }.first()` for each file.
   Another is to pass `.collect()` as a single `path csvs` input: both files
   are staged under their own names, so `--data .` still works. Why is
   `first()` or `collect()` needed when there are several cohorts?

   Add `storeDir params.data` to the download process. Nextflow then skips
   the task when its output already exists in `../data`, and writes new
   downloads there. Run the workflow and confirm that existing files are
   reused. Add `executor 'local'` so that downloads stay on the host that
   runs Nextflow, even after Task 6. This is equivalent to `localrule: True`
   in Exercise 2.

   **When are checksums checked?** As in Exercise 2, verification runs only
   when the download task runs. Edit a copy of `md5sums.txt` to give
   `Model.csv` a wrong expected hash, and pass the copy as input. Move only
   `Model.csv` aside and rerun. Confirm that verification fails and that no
   bad `Model.csv` appears in `../data`. Restore the correct checksums, rerun,
   and avoid downloading the large gene-effect matrix again.
6. **Run on Slurm with a configuration file.** Create
   `analysis/nextflow.config`. Nextflow reads it automatically. Move the
   resource settings out of `main.nf` and into the configuration with
   `withName:` selectors. The comparison uses 2 CPUs, 2 GB of memory, and 10
   minutes. Plotting uses 1 CPU, 1 GB, and 5 minutes. Then define two
   profiles: `standard` for local runs, and `slurm` with
   `process.executor = 'slurm'`, `process.queue = '<partition>'`, and
   `process.clusterOptions = '--account=<account>'`. Limit the number of
   queued jobs with `executor.queueSize`.

   Run `nextflow run main.nf -profile slurm`. Watch the jobs with `squeue`,
   and use `sacct` to compare the allocations with your configuration.
   Confirm that downloads still run locally. Nextflow keeps running and
   submits jobs while you wait, so start it inside tmux. What belongs in
   `nextflow.config`, and what belongs in the process itself? How does this
   compare with the Snakemake profile in Exercise 2?
7. **Report on the run.** Run the workflow again without `-resume`, so that
   the tasks actually execute, and add
   `-with-report reports/report.html -with-timeline reports/timeline.html -with-dag reports/dag.html`.
   Open the report and compare the CPU and memory each task used with what
   you requested. Is anything requested far too high or too low? Adjust
   `nextflow.config` and explain your choice. Which tasks ran in parallel
   according to the timeline?

**Optional tasks.** Try one or more of these if you finish early.

- **The `bin/` directory.** Nextflow adds `analysis/bin/` to `PATH` in every
  task. Move the executable scripts there and call them by name instead of
  passing them as inputs. Then edit a script and rerun with `-resume`. Does
  Nextflow notice the change? What does this mean for reproducibility?
- **Clean up.** The `work/` directory grows with every run. Try
  `nextflow clean -n` and then `nextflow clean -f` for an old run. Why does
  `-resume` stop working for runs that you have cleaned?
- **Stub runs.** Add a `stub:` block that only creates empty output files, and
  run with `-stub-run`. Compare this with `snakemake --dry-run`.
- **Parameter files.** Put the cohorts and genes into a YAML file and run with
  `-params-file`.

See the Nextflow documentation on
[processes](https://www.nextflow.io/docs/latest/process.html),
[channels](https://www.nextflow.io/docs/latest/channel.html),
[operators](https://www.nextflow.io/docs/latest/reference/operator.html), and
[caching and resuming](https://www.nextflow.io/docs/latest/cache-and-resume.html).
Directives such as `publishDir`, `storeDir`, `tag`, `cache`, and
`errorStrategy` are listed in the
[process reference](https://www.nextflow.io/docs/latest/reference/process.html).
Configuration and profiles are described under
[configuration](https://www.nextflow.io/docs/latest/config.html), and the
Slurm executor under
[executors](https://www.nextflow.io/docs/latest/executor.html#slurm).
Reports are described under
[reports](https://www.nextflow.io/docs/latest/reports.html).
