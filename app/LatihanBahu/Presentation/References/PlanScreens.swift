import SwiftUI

struct PlanScreen: View {
    let diary: TrainingDiary

    var body: some View {
        let items = diary.plan?.items ?? [], missing = Exercise.allCases.filter { exercise in !items.contains { $0.exercise == exercise } }
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(items) { item in PlanCard(item: item) }
                ForEach(missing) { exercise in
                    NavigationLink(value: Route.edit(PlanItem(exercise), isNew: true)) {
                        IconRow(symbol: "plus", title: "Tambah \(exercise.title)", detail: exercise.equipment, trailing: .chevron).padding(18).card()
                    }
                }
                if missing.isEmpty {
                    Text("Ketiga latihan yang bisa dihitung sudah masuk. Tombol tambah muncul bila ada yang dihentikan.")
                        .foregroundStyle(.inkSoft).padding(.top, 12)
                }
            }
            .padding(.horizontal, 24).padding(.top, 8)
        }
        .background(.backdrop)
        .barTitle("Rencana latihan")
    }
}

private struct PlanCard: View {
    let item: PlanItem

    var body: some View {
        ExerciseCard(movement: item.movements.first ?? Movement(exercise: item.exercise, side: .right)) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.exercise.title).font(.app(22, .semibold, relativeTo: .title2)).foregroundStyle(.ink)
                    .frame(width: 150, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                Text(item.scheduleText).font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
                    .frame(width: 150, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 12)
                HStack(alignment: .firstTextBaseline) {
                    Text(item.repsText).font(.app(40, .semibold, relativeTo: .title)).foregroundStyle(.ink)
                    Text("repetisi").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                    Spacer()
                    NavigationLink(value: Route.edit(item, isNew: false)) {
                        Text("Ubah").font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
                            .padding(.horizontal, 14).frame(minHeight: 44).background(.white, in: .capsule)
                    }
                    .accessibilityLabel("Ubah \(item.exercise.title)")
                }
            }
        }
    }
}

struct EditPlanScreen: View {
    let diary: TrainingDiary
    let item: PlanItem
    let isNew: Bool
    let onChanged: (PlanChange) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        TargetScreen(item: item, onStop: isNew ? nil : { stop() }, onSave: save)
    }

    private func save(_ new: PlanItem) {
        guard let change = PlanChange(from: isNew ? nil : item, to: new) else {
            dismiss()
            return
        }
        let items = (diary.plan?.items.filter { $0.exercise != new.exercise } ?? []) + [new]
        diary.save(Exercise.allCases.compactMap { exercise in items.first { $0.exercise == exercise } })
        onChanged(change)
    }

    private func stop() {
        diary.save(diary.plan?.items.filter { $0.exercise != item.exercise } ?? [])
        onChanged(PlanChange(stopped: item.exercise))
    }
}

struct PlanUpdatedScreen: View {
    let diary: TrainingDiary
    let change: PlanChange
    let onDone: () -> Void

    var body: some View {
        let item = diary.plan?.items.first { $0.exercise == change.exercise }
        let reference = diary.references.last { $0.movement.exercise == change.exercise }
        ScrollView {
            VStack(spacing: 26) {
                WatchFrame {
                    if let item, let movement = item.movements.first {
                        WatchMock(movement: movement, title: item.exercise.title, detail: "\(movement.side.title), \(item[movement.side] ?? 0) repetisi",
                                  buttons: [("Mulai", .main)])
                    } else {
                        Image(systemName: "applewatch").font(.system(size: 60, weight: .medium)).foregroundStyle(.inkSoft)
                    }
                }
                .padding(.top, 8)
                TitleBlock(title: "Rencana sudah diperbarui")
                VStack(spacing: 26) {
                    IconRow(symbol: "slider.horizontal.3", title: change.exercise.title, detail: change.text, trailing: .done, isFilled: true)
                    IconRow(symbol: "applewatch", title: diary.isPlanOnWatch ? "Terkirim ke Apple Watch" : "Menunggu Apple Watch",
                            detail: diary.isPlanOnWatch ? "Berlaku mulai set berikutnya" : "Terkirim sendiri saat jam dekat",
                            trailing: diary.isPlanOnWatch ? .done : .none, isFilled: diary.isPlanOnWatch)
                    IconRow(symbol: "person", title: reference == nil ? "Belum ada acuan" : "Acuan tidak berubah",
                            detail: reference.map { "Tetap acuan \($0.recorded.dayMonth)" } ?? "Rekam di jam bersama fisioterapis")
                }
                .padding(18).card()
            }
            .padding(.horizontal, 24)
        }
        .background { ZStack { Color.backdrop; Glow(center: UnitPoint(x: 0.5, y: 0.2)) }.ignoresSafeArea() }
        .bottomActions { Button("Selesai", action: onDone).buttonStyle(.pill(.dark)) }
        .navigationBarBackButtonHidden()
        .barTitle("")
    }
}
