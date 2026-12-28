# eleccionesandalucia 0.2.0

The package has been redesigned. Code written for 0.1.0 needs changes.

* The results of all elections are now part of the package. Nothing is
  downloaded or stored on the computer, and there are no dependencies.
* Two functions replace the previous four. `andalusia_results()` returns the
  votes of each party and `andalusia_turnout()` the electorate and turnout, both
  at any level: region, province, municipality, district, census section or
  polling station.
* New `lineage` of each party, which links it to its predecessors and
  successors. With `by = "lineage"`, results can be compared across all
  elections.
* `party` now identifies each party with a consistent name, and `party_name` is
  written with accents and capitals. Lists of the same party with different
  names are added up; `by = "party_list"` returns them as in the source.
* New columns: `seats`, for the region and the provinces, `share`, `turnout`
  and `colour`, with the usual colour of each party.
* Municipality names are written with accents and capitals, and are the same in
  every election.
* Codes include those of the larger areas, as in INE files: five digits for
  municipalities and ten for census sections.
* New vignette, `vignette("eleccionesandalucia")`.
* The data come from edition `data-2026-12-28`.

# eleccionesandalucia 0.1.0

* First version, with data edition `data-2026-12-21`.
