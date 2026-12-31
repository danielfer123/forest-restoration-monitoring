[README.md](https://github.com/user-attachments/files/37042246/README.md)
# Forest restoration monitoring in Mexico

**Montane cloud forest · 2,095 saplings · 57 sites · 11 species · 24 months**

[![Open the interactive dashboard](https://img.shields.io/badge/Open_live_dashboard-Posit_Connect_Cloud-14594b?style=for-the-badge)](https://01a2caac-f4b7-e0b0-0532-ee8861ad9086.share.connect.posit.cloud/)

[Launch Shiny](https://01a2caac-f4b7-e0b0-0532-ee8861ad9086.share.connect.posit.cloud/) · [Source data on Dryad](https://doi.org/10.5061/dryad.k98sf7mn7) · [Run locally](#run-locally)

How many planted saplings were recorded alive after two years, and which sites need follow-up? This independent secondary analysis uses published observations by Toledo-Aceves (2026). The KoboToolbox project contains a working copy of those observations. The original researchers collected the field data.

**At month 24, 1,158 of 2,019 assessed saplings were alive (57.4%).** All 76 unknown outcomes came from two sites. The first monitoring action is to check the visit logs for sites 31 and 49 before drawing conclusions about mortality.

## 1. From field observations to the dashboard

The diagram separates the original dataset, the working copy and the code that runs on Posit Connect Cloud. R compares the two datasets by record ID. Adding them together would count the same saplings twice.

```mermaid
flowchart TD
    A["Published observations on Dryad"] --> B["dryad.csv · fixed reference"]
    A --> C["KoboToolbox · working copy"]
    C -->|"Read-only API requests"| D["kobo.R · retrieve and standardise"]
    E["kobo_fields.csv · field mapping"] --> D
    D --> F["core.R · validate records"]
    B --> G["Compare IDs and field values"]
    F --> G
    G --> H["app.R · Shiny on Posit Connect Cloud"]
    B -->|"Fallback at startup"| H
    H --> I["Interactive charts and map"]
    H --> J["Selection and site review CSVs"]
```

**Try it.** Open the dashboard, choose **Month 24**, leave species and land use at **All**, then choose **Full** under **Site care (year 2)**. The reference data give 604 alive among 917 assessed across 24 sites (65.9%). Select **Reset** to return to all records. Care was observed, so this comparison cannot establish a treatment effect.

## 2. How a Kobo update reaches Shiny

The status line reports the data source and last successful sync time in UTC. New, changed and absent counts compare Kobo with the fixed Dryad reference. They do not measure changes since the previous refresh.

```mermaid
flowchart TD
    A["Start a Shiny session"] --> B{"Token and project UID available?"}
    B -->|No| C["Display Dryad reference"]
    B -->|Yes| D{"Refresh due for this process?"}
    D -->|No| E["Reuse cached result"]
    D -->|Yes| F["Read form and all submission pages"]
    F --> G{"Download complete and records valid?"}
    G -->|Yes| H["Compare with Dryad and cache the new data"]
    G -->|No| I["Show warning and keep last good data or Dryad"]
    H --> J["Update session status and data"]
    I --> J
    E --> J
    J -->|"Active session timer · default 10 minutes"| D
```

The API requests up to 1,000 records per page and follows the next-page link. A fresh download replaces the current working dataset only after validation. One invalid row can delay the entire update. The cache is shared within a running R process and disappears on restart. An idle deployment does not guarantee continuous background polling.

## 3. Which issues stop a refresh?

A **failed check** prevents a new batch from replacing the displayed data. A **review flag** preserves the observation and asks a person to investigate.

```mermaid
flowchart TD
    A["Map form answers to source codes"] --> B{"Required fields present and IDs unique?"}
    B -->|No| X["Reject batch and display warning"]
    B -->|Yes| C{"Recognised codes and valid coordinates?"}
    C -->|No| X
    C -->|Yes| D{"Site attributes consistent within each site?"}
    D -->|No| X
    D -->|Yes| E["Keep records and count missing fields"]
    E --> F{"Alive after a recorded death?"}
    F -->|Yes| G["Flag history for review and retain original values"]
    F -->|No| H["Retain recorded history"]
    G --> I["Include in primary analysis"]
    H --> I
```

The review looks across all three visits, skipping unknown states. A sequence such as **dead → unknown → alive** is flagged. A reviewer should check tree identity, transcription and possible resprouting before making any correction. The dashboard does not write corrections to Kobo.

### Data dictionary

| Source field | Interpretation |
|---|---|
| `source_id` | One-based row number in the original snapshot, mapped to the corresponding Kobo question. Preserve the original ordering. |
| `site_id` | Site identifier and bootstrap cluster. Codes are nonconsecutive. |
| `latitude`, `longitude` | Generalised site coordinates. Sites 49 and 51 share a mapped position. |
| `species` | Source species code. Use the original codes for joins. |
| `elevation`, `CMD` | Elevation in metres and climate moisture deficit. Kobo uses `cmd`. |
| `landuse` | Shaded coffee, pasture or secondary forest. |
| `care_1`, `care_2` | Observed maintenance in years one and two. Unknown care is distinct from no care. |
| `height_0`, `RGR_2` | Initial height in cm and relative height growth at two years. Kobo uses `rgr_2`. |
| `surv_0`, `surv_1`, `surv_2` | Status at months 1, 12 and 24. Alive = 1, dead = 0, unknown = NA. |

The mapping covers 14 measurements and identifiers plus `source_id`. The separate GPS question, verification checkbox and free-text quality notes are outside this mapping.

## 4. Survival and uncertainty

Each visit has its own denominator. The trend connects three observed proportions. It does not estimate individual time to death.

```mermaid
flowchart TD
    A["Apply species, land use and care filters"] --> B["Select a visit"]
    B --> C{"Status known?"}
    C -->|No| D["Report as unknown"]
    C -->|Yes| E["Count alive and dead by site"]
    E --> F["Pool counts across sites"]
    F --> G["Survival = 100 × alive / assessed"]
    E --> H{"At least five assessed sites?"}
    H -->|No| I["Withhold interval"]
    H -->|Yes| J["Resample whole sites with replacement"]
    J --> K["Recalculate pooled survival for each draw"]
    K --> L["Report the 2.5th and 97.5th percentiles"]
```

| Month | Assessed | Alive | Dead | Unknown | Survival | 95% site bootstrap interval |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 2,044 | 2,002 | 42 | 51 | 97.9% | 97.3–98.5% |
| 12 | 2,050 | 1,511 | 539 | 45 | 73.7% | 69.7–77.6% |
| 24 | 2,019 | 1,158 | 861 | 76 | 57.4% | 52.0–62.7% |

These are reference results. A live Kobo update can change them. The analysis uses seed 42, 10,000 draws per visit and 2,000 per comparison. Resampling sites keeps saplings from the same site together. Larger sites contribute more assessed saplings to the pooled estimate. The interval cannot correct systematic gaps in follow-up. With zero assessed individuals, survival is undefined.

## 5. Sensitivity to missing and inconsistent records

The month 24 scenarios change one assumption at a time. The source file stays unchanged.

```mermaid
flowchart TD
    A["2,095 sapling histories"] --> B["Recorded outcomes"]
    B --> C["1,158 alive / 2,019 assessed · 57.36%"]
    A --> D["Assign the 76 unknown outcomes"]
    D --> E["All dead · 55.27%"]
    D --> F["All alive · 58.90%"]
    A --> G["Review 48 flagged histories"]
    G --> H["Exclude flagged histories · 56.34%"]
    G --> I["Code flagged known outcomes as dead · 55.03%"]
    G --> J["Code flagged known outcomes as alive · 57.36%"]
```

Of 48 flagged histories, 47 were recorded alive at month 24 and one was unknown. Excluding them removes 47 survivors and zero confirmed deaths. This explains the downward shift. The extreme missing-status scenarios answer a different question from the bootstrap interval.

## 6. From results to follow-up

The site queue applies to the current selection. One site can trigger multiple actions. The 50% threshold and minimum of ten assessments are illustrative rules for this exercise.

```mermaid
flowchart TD
    A["Review one site at the selected visit"] --> B{"Any assessed saplings?"}
    B -->|No| C["Check the entire visit log"]
    B -->|Yes| D{"Any missing outcomes?"}
    D -->|Yes| E["Recover missing observations"]
    D -->|No| F["Check sample size and survival"]
    E --> F
    F --> G{"At least 10 assessed and survival below 50%?"}
    G -->|Yes| H["Recommend field verification"]
    G -->|No| I["Check history flags and care records"]
    H --> I
    C --> I
    I --> J["Export site review CSV for human follow-up"]
```

**Example.** Sites 31 and 49 each have 38 unknown outcomes at month 24. Check whether the surveys took place and whether records were transferred. The cause is unresolved. A missing assessment alone does not establish mortality.

### Dashboard guide

| Tab | Question it answers |
|---|---|
| Overview | How did recorded survival and coverage vary by visit and site? |
| Species & management | How do species, care and land-use groups compare? |
| Environment | How do site outcomes vary with elevation and moisture deficit? What growth was recorded among survivors? |
| Data quality | Which fields are incomplete and which histories need verification? |
| Sensitivity | How much do alternative assumptions change the estimate? |
| Monitoring & evaluation | Which sites warrant follow-up, and why? |
| Methods | Which definitions, assumptions and limits apply? |

Changing filters recalculates results from the current dataset without waiting for a new API request. The trend and selection export retain all visits. The site review export reflects the selected assessment.

## 7. Run locally

Download or clone this repository and open R in its root directory. Install the packages once and start the app.

```r
install.packages(c("shiny", "plotly", "leaflet", "curl", "jsonlite"))
shiny::runApp(".")
```

Without Kobo credentials the dashboard uses the bundled reference. The map needs internet access for background tiles. For deployment, select Shiny, branch `main` and primary file `app.R` in Posit Connect Cloud. The package manifest is [manifest.json](manifest.json).

| File | Role |
|---|---|
| [app.R](app.R) | Shiny interface, filters, refresh timer, plots, map and exports |
| [core.R](core.R) | Validation, site summaries, bootstrap, growth and sensitivity calculations |
| [kobo.R](kobo.R) | API requests, mapping, comparison and in-memory fallback |
| [kobo_fields.csv](kobo_fields.csv) | Form question names and source columns |
| [dryad.csv](dryad.csv) | Fixed reference dataset |

### Optional connection to a compatible Kobo project

Configure environment variables privately in the R session or in Connect Cloud Secrets.

| Name | Purpose |
|---|---|
| `KOBO_TOKEN` | Private API token for an account with read access |
| `KOBO_UID` | Asset UID for the corresponding form |
| `KOBO_URL` | Defaults to https://kf.kobotoolbox.org |
| `KOBO_REFRESH_MINUTES` | Defaults to 10 minutes |

Never commit credentials or a local environment file. The public dashboard allows CSV downloads including mapped coordinates. Only connect data cleared for public release. Test new forms in a separate private project. Running `kobo_inspect()` rewrites the mapping file, so use a working copy when changing forms.

## 8. Future field monitoring design

The current schema stores three visits in one row per sapling. The following design is a proposal for repeated field visits. It has not been implemented in this dashboard.

```mermaid
flowchart TD
    A["Register site and plot"] --> B["Assign a permanent tree tag"]
    B --> C["Record a dated visit in a separate field form"]
    C --> D["Check tag, date, status and measurement units"]
    D --> E{"Review required?"}
    E -->|Yes| F["Check evidence and log the decision"]
    F --> G["Store a reviewed visit with its history"]
    E -->|No| G
    G --> H["Release approved aggregate indicators"]
    G -->|"Next visit to the same tree"| C
```

A permanent tag and dated visits would support monitoring beyond 24 months. The current row ID cannot substitute for a physical tree tag. Keep precise locations and unreviewed submissions out of public outputs.

## Source and contributions

**Original data** · Tarin Toledo-Aceves (2026). [Tropical montane cloud forest restoration plantings](https://doi.org/10.5061/dryad.k98sf7mn7). Dryad.

**Independent portfolio project** · [Daniel Fernando Angulo Cerón](https://github.com/danielfer123). Secondary analysis, KoboToolbox integration and dashboard deployment. AI tools assisted with programming, analysis and documentation. This exercise does not represent an evaluation by the original researchers or by Trillion Trees.
