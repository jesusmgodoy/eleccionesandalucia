# Draws man/figures/README-share.png: every lineage that has won seats. Run from
# the package folder, with the package installed.
library(eleccionesandalucia)

r <- andalusia_results(by = "lineage")
years <- andalusia_elections$year
shares <- tapply(r$share, list(factor(r$year, years), r$lineage), sum)

# The usual colours of five of these parties are green, and their lines cross:
# these ones can be told apart, also by colour-blind readers. UCD and Podemos
# stood only once, so they are a point.
colours <- c(
  "PP" = "#257de0", "PSOE-A" = "#ec4647", "IU" = "#6a4ce2", "PA" = "#ee7fac",
  "Cs" = "#f2a600", "VOX" = "#008a17", "Adelante Andalucía" = "#00b894",
  "UCD" = "#666666", "Podemos" = "#666666"
)
stopifnot(setequal(names(colours), r$lineage[r$seats > 0]))
ink <- "#191919"
muted <- "#666666"

ragg::agg_png("man/figures/README-share.png", width = 1600, height = 1060, res = 200)
par(mar = c(3.4, 2.6, 2.2, 10.6), family = "Helvetica", cex = 0.85, las = 1)
plot(NULL, xlim = range(years), ylim = c(0, 54), axes = FALSE, ann = FALSE, xaxs = "i", yaxs = "i")
abline(h = seq(0, 50, 10), col = "#e6e6e6", lwd = 0.8)
axis(2, seq(0, 50, 10), paste0(seq(0, 50, 10), "%"), tick = FALSE, line = -0.6, col.axis = muted)
# 1994 and 1996 are too close for two labels.
axis(1, years, FALSE, col = NA, col.ticks = "#b3b3b3", tcl = -0.25)
axis(1, years[years != 1996], tick = FALSE, line = -0.6, col.axis = muted, gap.axis = 0)
for (i in rev(names(colours))) {
  # Lines stop where the party did not stand.
  lines(years, shares[, i], col = colours[i], lwd = 2.4, xpd = NA)
  points(years, shares[, i], col = "white", bg = colours[i], pch = 21, cex = 1.15, lwd = 1.2, xpd = NA)
}

label <- function(party, x, y, text = party, adj = 0) {
  last <- tail(shares[!is.na(shares[, party]), party], 1)
  text(x, y, sprintf("%s  %.1f%%", text, last), adj = c(adj, 0.5), col = ink, xpd = NA)
}
for (party in c("PP", "PSOE-A", "VOX", "Adelante Andalucía")) {
  label(party, 2026.7, shares["2026", party])
}
label("IU", 2026.7, shares["2026", "IU"], "IU / Por Andalucía")
label("Cs", 2022.5, 2, "Ciudadanos")
label("PA", 2014.9, 4.3, "PSA / PA", adj = 1)
text(1982.1, shares["1982", "UCD"] + 1.6, "UCD", adj = 0, col = ink, cex = 0.9)
text(2014.5, shares["2015", "Podemos"], "Podemos", adj = 1, col = ink)
text(2018, shares["2018", "IU"] - 1.8, "1", col = ink, cex = 0.75)

mtext("Share of valid votes of every party that has won seats", adj = 0, line = 0.9,
      at = 1979.6, col = ink, font = 2)
mtext("1  Adelante Andalucía, coalition of Podemos and Izquierda Unida in 2018.",
      side = 1, adj = 0, line = 2.1, at = 1979.6, col = muted, cex = 0.72)
invisible(dev.off())
