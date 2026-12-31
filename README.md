[README (1).md](https://github.com/user-attachments/files/37042427/README.1.md)
# Forest restoration monitoring in Mexico
[![DOI](https://zenodo.org/badge/github/1519058619.svg)](https://doi.org/10.5281/zenodo.25825132)

**Montane cloud forest · 2,095 saplings · 57 sites · 11 species · 24 months**

[![Open the interactive dashboard](https://img.shields.io/badge/Open_live_dashboard-Posit_Connect_Cloud-14594b?style=for-the-badge)](https://01a2caac-f4b7-e0b0-0532-ee8861ad9086.share.connect.posit.cloud/)

[Launch Shiny](https://01a2caac-f4b7-e0b0-0532-ee8861ad9086.share.connect.posit.cloud/) · [Source data on Dryad](https://doi.org/10.5061/dryad.k98sf7mn7) · [Study design](#study-design) · [Data dictionary](#data-dictionary) · [Species](#species-and-survival-at-month-24) · [Run locally](#7-run-locally)

How many planted saplings were recorded alive after two years, and which sites need follow-up? This independent secondary analysis uses published observations by Toledo-Aceves (2026). The KoboToolbox project contains a working copy of those observations. The original researchers collected the field data.

**At month 24, 1,158 of 2,019 assessed saplings were alive (57.4%).** All 76 unknown outcomes came from two sites. The first monitoring action is to check the visit logs for sites 31 and 49 before drawing conclusions about mortality.

## Study design

The original study examined how environmental gradients and management relate to the establishment of 11 old-growth forest tree species in Mexican tropical montane cloud forest landscapes. The [published article](https://doi.org/10.1016/j.ecoleng.2026.108054) describes 60 planting sites. The Dryad file used here contains **57 distinct site IDs** across 36 secondary forest sites, 11 pastures and 10 shaded coffee plantations. The difference in site counts remains unresolved. All dashboard results use the records available in the file.

Each row represents one sapling. Initial height was measured at planting. Survival was recorded after one month, one year and two years. The dashboard summarises these observations independently of the models in the original article.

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

The reference CSV contains 14 fields. The dashboard adds `source_id` to match each row to its Kobo copy. In the source, `NA` means data were unavailable. A zero in a survival field means a recorded death.

| Field | Definition | Unit or coding |
|---|---|---|
| `source_id` | Row number in the frozen reference, excluding the header | Derived ID starting at 1. Preserve the original order. |
| `site_id` | Restoration site and bootstrap cluster | Nonconsecutive numeric code |
| `latitude` | Generalised latitude of the site centroid | WGS84 decimal degrees |
| `longitude` | Generalised longitude of the site centroid | WGS84 decimal degrees |
| `species` | Tree species | Case-sensitive code in the table below |
| `elevation` | Elevation at the planting site | Metres above sea level |
| `CMD` | Hargreaves climate moisture deficit | Source scale. Kobo field `cmd` |
| `landuse` | Land use at the restoration site | `pasture` = pasture, `coffee` = shaded coffee plantation, `secondary` = secondary forest |
| `care_1` | Observed maintenance during year 1 | `no`, `limited`, `full` or missing |
| `care_2` | Observed maintenance during year 2 | Same categories, assessed separately |
| `height_0` | Sapling height at planting | cm |
| `surv_0` | Survival one month after planting | 1 alive, 0 dead, NA unknown |
| `surv_1` | Survival 12 months after planting | 1 alive, 0 dead, NA unknown |
| `surv_2` | Survival 24 months after planting | 1 alive, 0 dead, NA unknown |
| `RGR_2` | Relative height growth rate at two years | cm cm⁻¹ yr⁻¹. Kobo field `rgr_2` |

**Location privacy.** The researchers generalised site centroids to protect participating landowners. Saplings at a site share coordinates, and even distinct sites can share a mapped location, as sites 49 and 51 do. Group by `site_id`. These coordinates cannot locate individual trees or support precise distance measurements.

**Growth coverage.** The reference file reports relative growth for 1,116 of the 1,158 saplings recorded alive at month 24. The remaining 42 survivors have no growth value. Species medians use available values only, including 73 negative observations across the dataset. Interpret these summaries as growth among measured survivors.

**Kobo mapping.** The separate GPS question, verification checkbox and free-text quality notes are outside the 15 mapped fields.

### How to interpret site care

The same field criteria apply separately to both years. The categories describe evidence of vegetation control and livestock exclusion. They are observational. Unknown care means that the assessment is unavailable.

| Code | Field evidence | Interpretation |
|---|---|---|
| `no` | Dense herbs or climbers, overtopped saplings, lack of recent weeding or livestock damage, with no observed protective barriers or maintenance | No evidence of active care |
| `limited` | Ground clear at inspection but signs of earlier suppression, dry vegetation, intermittent livestock disturbance or incomplete fencing | Occasional or irregular maintenance |
| `full` | Repeated vegetation control, typically at least twice a year, and effective livestock exclusion without evidence of browsing or trampling | Sustained maintenance |

The dashboard filter uses **year 2** care. When viewing month 1 or 12, it groups saplings by their later care status. Differences at those earlier visits cannot be attributed to later maintenance.

### Species and survival at month 24

These counts refer to the unfiltered Dryad snapshot. Survival is the percentage alive among assessed saplings of each species. The counts show the contribution of each species to the overall estimate.

| Code | Scientific name | Records | Assessed | Alive | Unknown | Survival |
|---|---|---:|---:|---:|---:|---:|
| `JP` | *Juglans pyriformis* | 161 | 155 | 71 | 6 | 45.8% |
| `PL` | *Persea longipes* | 192 | 184 | 115 | 8 | 62.5% |
| `PS` | *Persea schiedeana* | 199 | 192 | 76 | 7 | 39.6% |
| `QD` | *Quercus delgadoana* | 208 | 200 | 91 | 8 | 45.5% |
| `QM` | *Quercus meavei* | 204 | 197 | 103 | 7 | 52.3% |
| `QCa` | *Quercus calophylla* | 164 | 158 | 90 | 6 | 57.0% |
| `QCo` | *Quercus cortesii* | 203 | 195 | 87 | 8 | 44.6% |
| `QG` | *Quercus germana* | 173 | 168 | 140 | 5 | 83.3% |
| `QP` | *Quercus pinnativenulosa* | 208 | 200 | 117 | 8 | 58.5% |
| `QS` | *Quercus sartorii* | 214 | 207 | 138 | 7 | 66.7% |
| `QX` | *Quercus xalapensis* | 169 | 163 | 130 | 6 | 79.8% |
| | **All species** | **2,095** | **2,019** | **1,158** | **76** | **57.4%** |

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

**Original research** · Toledo-Aceves, T., Villaseñor, E., Cabrera-Valenzuela, H. A., Vázquez-Corzas, F. G., Chévez, E., & Álvarez Clare, S. (2026). [Tree establishment in multifunctional landscapes: Environmental gradients and management in tropical montane forest restoration](https://doi.org/10.1016/j.ecoleng.2026.108054). *Ecological Engineering, 231*, 108054.

**Original data** · Tarin Toledo-Aceves (2026). [Tropical montane cloud forest restoration plantings](https://doi.org/10.5061/dryad.k98sf7mn7). Dryad.

**Independent portfolio project** · [Daniel Fernando Angulo Cerón](https://github.com/danielfer123). Secondary analysis, KoboToolbox integration and dashboard deployment. AI tools assisted with programming, analysis and documentation. This exercise does not represent an evaluation by the original researchers or by Trillion Trees.
## License

### Software

The original software and associated documentation are
released under the [MIT License](LICENSE).

Copyright (c) 2026 Daniel Fernando Angulo Cerón.

### Research Data

The original ecological dataset is available under the
[CC0 1.0 Public Domain Dedication](https://creativecommons.org/publicdomain/zero/1.0/).

Toledo-Aceves, T. (2026).
Tropical montane cloud forest restoration plantings.
Dryad.

https://doi.org/10.5061/dryad.k98sf7mn7

The original dataset retains its CC0 designation independently
of the software license.
