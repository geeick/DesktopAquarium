import SwiftUI

@MainActor
struct AquariumManagementView: View {
    @ObservedObject var aquarium: AquariumManager
    @State private var draft: [Species: Int] = [:]
    private var total: Int { draft.values.reduce(0,+) }
    private let rates: [(Double,String)] = [(0,"Paused"),(1,"Real time · 24 hours"),(12,"Fast · 2 hours"),(60,"Quick · 24 minutes"),(360,"Very fast · 4 minutes")]
    var body: some View {
        TabView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Creature population").font(.title2.bold())
                Text("Current: \(aquarium.population) · Planned: \(total)/16").foregroundStyle(.secondary)
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(Species.allCases, id: \.self) { species in
                            HStack {
                                SpeciesSprite(species: species).frame(width: 65,height: 40)
                                Text(species.rawValue.capitalized)
                                Spacer()
                                Text("Now: \(aquarium.speciesCounts[species, default: 0])").foregroundStyle(.secondary)
                                Stepper(value: Binding(get: { draft[species, default: 0] }, set: { draft[species] = $0 }), in: 0...16) {
                                    Text("\(draft[species, default: 0])").monospacedDigit().frame(width: 30)
                                }.frame(width: 95)
                            }
                        }
                    }
                }
                Toggle("Allow breeding and random creature events", isOn: $aquarium.naturalPopulation)
                HStack {
                    Button("Reload Counts") { draft = aquarium.speciesCounts }
                    Button("Set All to Zero") { draft = [:] }
                    Spacer()
                    Button("Apply Population") { aquarium.applyPopulation(draft) }.buttonStyle(.borderedProminent).disabled(total > 16)
                }
                Text("Applying keeps matching individuals, removes surplus creatures and disables automatic population changes. Counts include eggs.").font(.caption).foregroundStyle(.secondary)
            }.padding(20).tabItem { Label("Creatures", systemImage: "fish") }
            VStack(alignment: .leading, spacing: 12) {
                Text("Plant garden").font(.title2.bold())
                Picker("Growth speed", selection: Binding(get: { aquarium.plantGrowthRate }, set: { aquarium.setPlantGrowthRate($0) })) {
                    ForEach(rates.indices, id: \.self) { i in Text(rates[i].1).tag(rates[i].0) }
                }
                Text("Time for a new seedling to mature without feeding. Growth continues while the app is closed at the selected rate.").font(.caption).foregroundStyle(.secondary)
                Toggle("Natural Plant Spread", isOn: $aquarium.plantSpread)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(aquarium.plantDetails.enumerated()), id: \.element.id) { entry in
                            let plant = entry.element
                            VStack(alignment: .leading) {
                                Text("Plant \(entry.offset + 1) · \(["Green kelp","Glowing seaweed","Purple coral","Pink coral"][(plant.style ?? 0) % 4])").font(.headline)
                                ProgressView(value: plant.growth, total: 24)
                                HStack {
                                    Text("\(Int(plant.growth / 24 * 100))% grown").foregroundStyle(.secondary)
                                    Spacer()
                                    Button("Shrink") { aquarium.adjustPlant(plant.id, hours: -6) }
                                    Button("Feed +2h") { aquarium.adjustPlant(plant.id, hours: 2) }
                                    Button("Grow") { aquarium.adjustPlant(plant.id, hours: 6) }
                                    Button("Remove", role: .destructive) { aquarium.deletePlant(plant.id) }
                                }
                            }
                            Divider()
                        }
                    }
                }
                Text("Use Habitat > Plant Yourself to choose the location of new plants. Existing locations stay fixed.").font(.caption).foregroundStyle(.secondary)
            }.padding(20).tabItem { Label("Plants", systemImage: "leaf") }
        }.frame(minWidth: 580, minHeight: 600).onAppear { draft = aquarium.speciesCounts }
    }
}
