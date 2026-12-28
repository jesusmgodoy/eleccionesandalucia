# eleccionesandalucia

[![R-CMD-check](https://github.com/jesusmgodoy/eleccionesandalucia/actions/workflows/R-CMD-check.yml/badge.svg)](https://github.com/jesusmgodoy/eleccionesandalucia/actions/workflows/R-CMD-check.yml)

Results of the 13 elections to the Parliament of Andalusia, Spain, from 1982 to
2026, as an R package. It gives votes, vote share, seats and turnout for the whole
region, or by province, municipality, district, census section and polling station.

The data are included in the package, which has no dependencies and works offline.

## Installation

```r
# install.packages("remotes")
remotes::install_github("jesusmgodoy/eleccionesandalucia")
```

## Usage

`andalusia_results()` returns one row per area and party:

```r
library(eleccionesandalucia)

r <- andalusia_results(2026)
head(r[c("party", "votes", "share", "seats")], 5)
#>                party   votes     share seats
#> 1                 PP 1744728 41.558627    53
#> 2             PSOE-A  955584 22.761576    28
#> 3                VOX  580293 13.822315    15
#> 4 Adelante Andalucía  403560  9.612616     8
#> 5               PorA  266213  6.341073     5
```

`andalusia_turnout()` returns one row per area, with the electorate, the turnout
and the valid, blank and null votes:

```r
t <- andalusia_turnout(2026, "province")
t[c("province", "electorate", "voters", "turnout")]
#>   province electorate  voters  turnout
#> 1  Almería     535479  305312 57.01662
#> 2    Cádiz    1038180  606017 58.37302
#> 3  Córdoba     647580  433430 66.93073
#> 4  Granada     786058  485961 61.82254
#> 5   Huelva     407910  248844 61.00463
#> 6     Jaén     515386  344783 66.89801
#> 7   Málaga    1284162  762107 59.34664
#> 8  Sevilla    1598190 1057960 66.19739
```

Both take the same arguments:

| Argument | Values |
|---|---|
| `year` | One or more years. All elections by default. |
| `level` | `"region"` (default), `"province"`, `"municipality"`, `"district"`, `"section"` or `"station"`. |
| `cera` | Votes from abroad: `"include"` (default), `"exclude"` or `"only"`. |
| `by` | In `andalusia_results()`, what counts as a party: `"party"` (default), `"lineage"` or `"party_list"`. |

Two tables complete the package: `andalusia_elections`, with the date and number of
polling stations of each election, and `andalusia_parties`, with every party list,
its votes and its seats. For worked examples, see
`vignette("eleccionesandalucia")`, after installing with
`build_vignettes = TRUE`, or its
[source](vignettes/eleccionesandalucia.Rmd).

## Comparing parties over time

The source names parties as they appeared on the ballot. The same party can have
two acronyms in one election, and nothing links a party to the one it came from. The
package identifies each of them at three levels:

| Level | Meaning | Example |
|---|---|---|
| `party_list` | Name in the source | `PP - PARTIDO POPULAR` and `P.P. - PARTIDO POPULAR`, both in 2008 |
| `party` | The party or coalition that stood | `PP` |
| `lineage` | The party with its predecessors and successors | `PP`, which also covers AP in 1982 and AP-PDP-PL in 1986 |

With `by = "lineage"`, a series spans every change of name:

```r
s <- andalusia_results(by = "lineage")
xtabs(seats ~ year + lineage, s, subset = seats > 0)
#>       lineage
#> year   Adelante Andalucía Cs IU PA Podemos PP PSOE-A UCD VOX
#>   1982                  0  0  8  3       0 17     66  15   0
#>   1986                  0  0 19  2       0 28     60   0   0
#>   1990                  0  0 11 10       0 26     62   0   0
#>   1994                  0  0 20  3       0 41     45   0   0
#>   1996                  0  0 13  4       0 40     52   0   0
#>   2000                  0  0  6  5       0 46     52   0   0
#>   2004                  0  0  6  5       0 37     61   0   0
#>   2008                  0  0  6  0       0 47     56   0   0
#>   2012                  0  0 12  0       0 50     47   0   0
#>   2015                  0  9  5  0      15 33     47   0   0
#>   2018                  0 21 17  0       0 26     33   0  12
#>   2022                  2  0  5  0       0 58     30   0  14
#>   2026                  8  0  5  0       0 53     28   0  15
```

![Line chart of the share of valid votes, from 1982 to 2026, of the nine parties that have won seats: PP, PSOE-A, IU, PA, Ciudadanos, VOX, Adelante Andalucía, UCD and Podemos](man/figures/README-share.png)

These are the lineages with more than one name:

| Lineage | Parties and coalitions |
|---|---|
| `PP` | AP (1982), AP-PDP-PL (1986), PP (since 1990) |
| `IU` | PCA-PCE (1982), IU-CA (1986–1990), IULV-CA (1994–2015), Adelante Andalucía (2018 coalition), PorA (since 2022) |
| `PA` | PSA-PA (1982), PA (1986–1990), PA-PAP (1994), PA (1996–2004), CA (2008), PA (2012–2015) |
| `AxSí` | AxSí (2018), and the coalitions AL (2022) and Andalucistas-PA (2026) |
| `CDS` | CDS (1986–1990), Foro-CDS (1994), UC (1996), UC-CDS (2000) |
| `PCPA` | PCPA, and PCPE in 2012 and 2015 |
| `PTE-UC` | MUC (1986), PTE-UC (1990) |
| `EQUO` | EQUO (2012), EQUO-Iniciativa (2018) |

Coalitions do not always have a single heir. Adelante Andalucía stood for the first
time in 2018, as a coalition of Podemos and Izquierda Unida that won 17 seats. The
coalition broke up, and the name passed to the party that stood in 2022 and 2026. The
votes of 2018 can only count once, so they are placed in the `IU` lineage, where they
include those that Podemos brought, and `party` calls the coalition
`Adelante Andalucía (2018)`. `?andalusia_parties` explains each decision, and
`by = "party"` leaves the grouping to you.

## Party colours

The results include the usual colour of each party in the column `colour`, ready for
charts and maps:

```r
s <- subset(andalusia_results(2026), seats > 0)
s[c("party", "colour", "seats")]
#>                party  colour seats
#> 1                 PP #1D84CE    53
#> 2             PSOE-A #EF1C27    28
#> 3                VOX #63BE21    15
#> 4 Adelante Andalucía #24C87E     8
#> 5               PorA #009B7D     5

barplot(s$seats, names.arg = s$party, col = s$colour, border = NA)
```

There is no official list of colours: these are the ones that the English Wikipedia
gives to each party. Several are similar, so name the parties in the chart as well.

## About the data

**Source.** The figures come from the official SIEL API of the Junta de Andalucía.
[andalucia-siel-api](https://github.com/jesusmgodoy/andalucia-siel-api) collects,
verifies and publishes them in dated editions. This version of the package contains
edition `data-2026-12-28`.

**Seats.** The source gives them until 2015. Those of 2018, 2022 and 2026 come from
the official gazette (BOJA). As a check, the D'Hondt method was applied to the votes in
the package: it gives the official seats in 103 of the 104 combinations of election
and province. The exception is Almería in 1990, explained below.

**Elections of 1982, 1986 and 1990.** The package adds up polling stations. Since 1994
the sums equal the province totals of the source. In the first three elections those
totals come from a different count, and the sums differ from them by less than 0.5% in
the whole region, but by more in some provinces: in 1982, −13.5% in Málaga, +4.8% in
Sevilla and +2.3% in Cádiz, and in 1990, +1.4% in Cádiz. In Almería in 1990 a difference
of 0.1% is enough to change the last seat. The `seats` column always has the official
figure.

**Errors in the source.** Those that can be verified have been corrected, following
[documented rules](https://github.com/jesusmgodoy/andalucia-siel-api/blob/main/docs/corrections.md).
The rest are flagged: 7 polling stations in 1982, 4 in 1986 and 183 in 1990. At the
level `"station"`, `andalusia_turnout()` gives the status of each one in
`quality_status`; at the other levels, `flagged_stations` counts them.

**Votes from abroad.** The votes of citizens living abroad (CERA) are only known by
province. They are included in the region and the provinces, where they count towards
the seats, and never in smaller areas. Residents abroad vote much less, so
`cera = "exclude"` gives the turnout of those living in Spain. The source has no CERA
votes for 1982.

**Codes.** Provinces, municipalities, districts and census sections have the codes of
the Spanish statistics office (INE), stored as text, so they join directly with its
maps and tables. Sections are redrawn over time: use those of the year of the
election.

**Missing values.** `NA` means that the figure is unknown. A party without votes has a
zero, and a party that did not stand in a province has no row there.

## Attribution

When you share the data, the source requires this wording: *Información obtenida del
Portal de la Junta de Andalucía*. To cite the package, see
`citation("eleccionesandalucia")`.

This is an independent project, not affiliated with the Junta de Andalucía. For
general, European and local elections in Spain, see
[infoelectoral](https://cran.r-project.org/package=infoelectoral).

## Contributing

Please report problems in the
[issue tracker](https://github.com/jesusmgodoy/eleccionesandalucia/issues). Errors in
the figures themselves belong in the
[andalucia-siel-api tracker](https://github.com/jesusmgodoy/andalucia-siel-api/issues).

The party names and lineages are in
[`data-raw/parties.csv`](data-raw/parties.csv). To build the package with another data
edition, download its files and run `Rscript data-raw/tables.R <folder>`.

## License

The code is released under the MIT License. The data are subject to the
[terms of the source](https://resultadoseleccionesandalucia.es/aviso-legal.html).
