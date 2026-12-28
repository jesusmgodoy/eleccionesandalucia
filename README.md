# eleccionesandalucia

[![R-CMD-check](https://github.com/jesusmgodoy/eleccionesandalucia/actions/workflows/R-CMD-check.yml/badge.svg)](https://github.com/jesusmgodoy/eleccionesandalucia/actions/workflows/R-CMD-check.yml)

eleccionesandalucia is an R package that provides the results of the elections to
the Parliament of Andalusia, Spain, from 1982 to 2026. Results are available by
polling station, census section, municipality and province.

The package is modelled on
[infoelectoral](https://cran.r-project.org/package=infoelectoral), which covers
general, European and local elections in Spain but not regional ones.

## Installation

The package is not on CRAN. Install it from GitHub:

```r
# install.packages("remotes")
remotes::install_github("jesusmgodoy/eleccionesandalucia")
```

## Usage

Each function takes one or more election years and returns a data frame with one
row per area and party list.

| Function | Level |
|---|---|
| `andalusia_stations()` | Polling station |
| `andalusia_sections()` | Census section |
| `andalusia_municipalities()` | Municipality, or municipal district with `districts = TRUE` |
| `andalusia_provinces()` | Province |

Vote shares in the city of Granada in 2026:

```r
library(eleccionesandalucia)

m <- andalusia_municipalities(2026)
m$share <- round(100 * m$votes / m$valid_votes, 1)

granada <- subset(m, municipality_name == "GRANADA",
                  select = c(electorate, voters, party, votes, share))
print(head(granada, 5), row.names = FALSE)
#>  electorate voters              party votes share
#>      183408 129037                 PP 62246  48.6
#>      183408 129037             PSOE-A 26113  20.4
#>      183408 129037                VOX 15731  12.3
#>      183408 129037 ADELANTE ANDALUCÍA  9518   7.4
#>      183408 129037               PorA  8989   7.0
```

Votes for three parties in the last three elections:

```r
p <- andalusia_provinces(c(2018, 2022, 2026))
xtabs(votes ~ year + party, p, subset = party %in% c("PP", "PSOE-A", "VOX"))
#>       party
#> year        PP  PSOE-A     VOX
#>   2018  750778 1010889  396607
#>   2022 1589272  888325  496618
#>   2026 1744728  955584  580293
```

The first request for an election downloads between 7 and 12 MB. Later requests
read a local copy, which `andalusia_clear_cache()` deletes.

Two datasets are included: `andalusia_elections`, with the date and number of
polling stations of each election, and `andalusia_parties`, with every party list
that stood.

## Working with the data

Turnout figures such as `electorate` and `voters` belong to the area, so they are
repeated on the row of every party list. Keep one row per area before adding them
up:

```r
areas <- unique(p[c("year", "province_code", "electorate", "voters")])
aggregate(cbind(electorate, voters) ~ year, areas, sum)
#>   year electorate  voters
#> 1 2018    6542076 3699979
#> 2 2022    6641903 3728155
#> 3 2026    6812945 4244414
```

A missing value means that the figure is unknown, never that it is zero.

### Data quality

The official source contains errors. Those that can be verified have been
corrected, and the rest are flagged in the `quality_status` column of
`andalusia_stations()`. At the other levels, `flagged_stations` counts the flagged
polling stations included in each sum. They are found in three elections: 1982 (7
stations), 1986 (4) and 1990 (183, out of 6,651).

The [corrections guide](https://github.com/jesusmgodoy/andalucia-siel-api/blob/main/docs/corrections.md)
documents each rule and its evidence.

### Votes from abroad

Votes cast by Spanish citizens living abroad (CERA) are published by province
only. `andalusia_provinces()` includes them unless `cera = FALSE`; results by
section and municipality never do. The source has no CERA figures for 1982.

### Comparing parties over time

The source is not consistent with acronyms. In 2008, for instance, the Partido
Popular appears as "PP" in some provinces and as "P.P." in others. The `party`
column joins such spellings, while `acronym` and `party_name` keep the original
text.

Coalitions and successor parties are kept apart: AP, AP-PDP-PL and PP are three
different values, as are IU-CA, IULV-CA and PorA.

### Joining with maps and other statistics

Province, municipality and section codes are those of the Spanish statistics
office (INE), stored as text with their leading zeros. `section_id` is the
ten-digit section code that INE calls CUSEC. Section boundaries are redrawn
regularly, so use the ones in force on the date of the election.

## Data source

The figures come from the official SIEL API of the Junta de Andalucía. They are
collected and verified in
[andalucia-siel-api](https://github.com/jesusmgodoy/andalucia-siel-api), which
publishes them in dated editions. Each version of this package is tied to one
edition, currently `data-2026-12-21`, so that an analysis can be reproduced.

When you share the data, the source requires this attribution: *Información
obtenida del Portal de la Junta de Andalucía*. To cite the package, see
`citation("eleccionesandalucia")`.

This project is independent of the Junta de Andalucía and is not endorsed by it.

## Contributing

Please report problems in the
[issue tracker](https://github.com/jesusmgodoy/eleccionesandalucia/issues). Errors
in the figures themselves belong in the
[andalucia-siel-api tracker](https://github.com/jesusmgodoy/andalucia-siel-api/issues).

To move the package to a new data edition, download its files, run
`Rscript data-raw/tables.R <folder>`, and update `DESCRIPTION` and `NEWS.md`.

## License

The code is released under the MIT License. The data are subject to the
[terms of the source](https://resultadoseleccionesandalucia.es/aviso-legal.html).
