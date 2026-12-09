# Competitor analysis: woistac vs. Berlin's Kühle Orte map

Dec 9, 2026 · @Hyowon

## Bottom line

Kühle Orte and woistac solve different halves of the same problem, so woistac should complement the city map rather than fight it. Kühle Orte is a free, official Berlin map of parks, water spots and a small set of public "cool rooms" aimed at vulnerable people. woistac covers what the city map leaves out: everyday commercial places (cafés, restaurants, shops, malls) with AC status that users confirm in real time. Its edge is fresh, AC-specific data and a native mobile experience; its weakness is that it starts with no trust and no data, which the city map already has.

## What Kühle Orte is

The Kühle-Orte-Karte is a web map that Berlin's Senate health department launched on 13 August 2025 as part of its heat-protection portal, [berlin.de/hitzeschutz](https://www.berlin.de/hitzeschutz/). It was funded with EU NextGenerationEU money through the "Pakt ÖGD" digitization program.

- **What it shows:** outdoor "Kühle Orte" (green spaces, bathing spots, fountains, drinking-water fountains) and indoor "Kühle Räume" (libraries, town halls, churches, neighborhood centers, some shopping centers).
- **Who adds places:** the 12 district offices. Each district keeps its own list; for example Mitte lists 14 cool rooms and Neukölln 17, each with an address and opening hours. Owners of a suitable room can register it with their district. The city-wide dataset was last changed on 27 Nov 2026, is updated "as needed", and can be downloaded or used as a WFS service.
- **What a "cool room" promises:** a public room that stays cool, with seating, drinking water and toilets, free to use for a few hours. No district page sets a temperature limit or requires AC.
- **Who it is for:** older people, people with health conditions, homeless people and others at risk during heat warnings. It sits beside DWD heat warnings, health advice and the "Bärenhitze" campaign.
- **Format:** a web map at kuehle-orte.berlin.de in German and English (the English version calls cool rooms "Cooling centers"), with address search, filters and routing. Each cool room shows address, district, opening hours, wheelchair access and notes such as water and toilets. There is no dedicated app.

Its known weak spots showed up in a [Berliner Kurier field test](https://www.berliner-kurier.de/berlin/hitze-in-berlin-karte-zeigt-kuehle-orte-wollt-ihr-uns-verarschen-li.2349324) from 15 August 2025. The reporter found a public toilet, shaded cemeteries and a non-drinkable fountain listed as cool places, and concluded the map was useful mainly for drinking fountains and tree shade. He recommended churches, cinemas, U-Bahn stations and shopping malls instead.

## Side-by-side comparison

The two products overlap only on public indoor places; most of what each lists, the other does not.

| Dimension | Kühle Orte (city map) | woistac (planned) |
| --- | --- | --- |
| Goal | Public health: protect at-risk people during heat warnings | Comfort and convenience: find a cool place to sit, eat or work |
| Main users | Older people, people with health conditions, homeless people, carers | Residents, remote workers, parents, tourists |
| Places | Parks, water spots, fountains, plus well over 100 public cool rooms ("Cooling centers") across Berlin | Cafés, restaurants, shops, malls, cinemas, museums, libraries, plus user-added places |
| AC information | None. Cool rooms show hours and wheelchair access, but never whether there is AC | Core feature: AC status (confirmed, likely, no AC, unknown) |
| Data source | District offices curate lists | OSM import, category rules, user reports |
| Freshness | Updated "as needed" by staff; no per-place timestamp | Every report timestamped; status expires after 14 days |
| Coverage | Berlin only | Berlin first, built to work in any German city |
| Cost to user | Free, no ads | Free at launch; business model open |
| Platform | Web map, German and English, no app | Native iOS and Android app |
| Near me, search, filters | Address search, filters, routing with a search radius | GPS "near me", place and area search, category and open-now filters |
| Trust | Official city source | New, unknown brand; trust must be earned through accurate reports |
| Accessibility | Portal offers Easy German and sign language | Not planned for MVP |

## Where Kühle Orte is stronger

The city map wins on trust, reach and the needs of at-risk people.

- **Official and trusted.** It comes from the Senate and the districts, and sits on the same portal as the official DWD heat warnings.
- **Guaranteed access.** Cool rooms are free, with water, seating and toilets, and visitors don't have to buy anything. A café in woistac expects you to order.
- **Outdoor cooling.** Parks, bathing spots and drinking fountains are useful even without AC, and woistac doesn't plan to cover them.
- **Built-in promotion.** Heat warnings, posters, flyers and the Bärenhitze campaign send people to the portal for free.
- **Accessibility.** The portal offers Easy German and German Sign Language.

## Where woistac is stronger

woistac wins wherever the question is "where can I sit somewhere with real AC, right now, near me?"

- **Answers the AC question directly.** The city map never says whether a place has AC; the Kurier test showed "cool" can mean a shaded cemetery. woistac shows AC status per place.
- **Fresh data.** "AC confirmed 2 hours ago" beats a list kept by district staff with no date per place. A broken AC unit shows up in woistac within a day.
- **Far more places.** Thousands of cafés, restaurants, shops, malls and cinemas against about a hundred-plus cool rooms city-wide. Malls and cinemas, which the Kurier reporter recommended, are mostly missing from the city map.
- **Longer opening hours.** Many cool rooms open only a few hours on weekdays (some churches only around midday). Commercial places are open evenings and weekends, when heat often peaks.
- **Mobile-first.** A native app with GPS, search, filters and an "Open in Google Maps" button is faster to use on the street than a web map.
- **Not tied to one city.** The same app works in Hamburg, Munich or Cologne once their places are imported, while Hamburg, Cologne, Düsseldorf and Frankfurt each run their own local cool-places map.
- **Community.** Users who report places help each other, which brings people back during every heatwave.

## Positioning

On the two dimensions that matter for finding AC, woistac sits alone in the top-right corner.

&#91;embedded content: Positioning · AC data freshness vs. places covered\]

The empty top-left corner is where a partnership with the city could go: user reports on whether official cool rooms are actually cool and open.

## Other alternatives people use today

None of these answers "does it have AC right now", which leaves the niche open.

| Alternative | What people do with it | Gap woistac fills |
| --- | --- | --- |
| Google Maps, Apple Maps | Search "Klimaanlage" or read reviews hoping someone mentions AC | AC is rarely mentioned and never dated |
| OpenStreetMap apps | Some apps can show the `air_conditioning` tag | Only about 4,800 places in Germany are tagged |
| Other cities' official maps | Hamburg, Cologne, Düsseldorf and Frankfurt run cool-places maps like Berlin's | Same gap: public places only, no AC status |
| District PDF lists and flyers | Printed lists of cool rooms, such as Spandau's list | Static, hard to use on a phone |
| Shade maps such as the "Erfrischungskarte" | Find shade by the sun's position | Outdoor only, no indoor cooling |
| Word of mouth | Ask friends, or just go to a mall or cinema | Not searchable, not shared |

## Recommendations

Position woistac as the everyday AC finder and treat the city's cool rooms as a free, trusted layer inside it.

1. **Show cool rooms in woistac as their own category,** marked "official cool room, free entry" and linked to the city source. This gives at-risk users a reason to use woistac too, and makes the map fuller from day one.
2. **Import the official dataset.** The cool-rooms data can be downloaded from the map or read as a WFS service. Check its license before launch and credit the source in the app.
3. **Lead marketing with what the city map can't do:** "real AC, confirmed today, near you", and the cafés, malls and cinemas that aren't on the official map.
4. **Stay away from health claims.** woistac is a convenience app, not a heat-emergency service. Point users to the city's heat warnings and 112 in the app.
5. **Later, offer reports back to the city.** If woistac users confirm that a cool room is actually cool or closed, that's useful to the districts and could lead to an official partnership.

## Sources

- [Senate press release launching the heat-protection portal and cool-places map](https://www.berlin.de/sen/wgp/presse/2025/pressemitteilung.1589580.php), 13 Aug 2025
- [Hitzeschutz Berlin portal](https://www.berlin.de/hitzeschutz/)
- [Senate press release on cool rooms in the districts](https://www.berlin.de/sen/wgp/presse/2026/pressemitteilung.1685884.php), 25 Jun 2026
- [Kühle Räume in Berlin Mitte](https://www.berlin.de/ba-mitte/politik-und-verwaltung/aemter/gesundheitsamt/hitzeschutz/artikel.1687028.php)
- [Kühle Räume in Neukölln](https://www.berlin.de/hitzeschutz/bezirksaktivitaeten/neukoelln/kuehle-raeume-in-neukoelln-1689785.php)
- [Berliner Kurier field test of the map](https://www.berliner-kurier.de/berlin/hitze-in-berlin-karte-zeigt-kuehle-orte-wollt-ihr-uns-verarschen-li.2349324), 15 Aug 2025

The map itself, kuehle-orte.berlin.de/hsp/, was checked in a browser on 9 Dec 2026. Other cities: Hamburg launched a similar map in August 2025 (netzwelt.de), Frankfurt and other Hessian cities run their own (hessenschau.de), and Cologne has a citizen-built cool-places map (stadt-koeln.de).
