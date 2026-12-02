# Reproducible R Environment (`renv`)

This repository uses [`renv`](https://rstudio.github.io/renv/) to lock exact CRAN and Bioconductor package versions in `renv.lock` so all scripts run reproducibly across machines without affecting your global R library.

### Restoring & Using the Environment

1. Clone the repository and open R or RStudio with the working directory set to the repository root (`impc_mouse_database/`).
2. Automatic activation: Opening R in this folder automatically runs `.Rprofile`, which activates the project's `renv` environment and installs `renv` if it is not already present.
3. Install the exact package versions recorded in `renv.lock` by running the following in the R console:
   ```r
   renv::restore()
   ```
   *(Type `y` when prompted to confirm package installation.)*
   
4. Verify the environment is synchronized with the lockfile:
   ```r
   renv::status()
   ```
5. Run the scripts: Once restored, run any `.R` file inside `scripts/` normally and R will automatically load packages from the isolated project library.
