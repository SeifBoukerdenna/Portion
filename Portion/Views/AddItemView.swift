//
//  AddItemView.swift
//  Portion
//

import SwiftUI
import PhotosUI

struct AddItemView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var selectedImages: [UIImage] = []
    @State private var showCamera = false
    @State private var cameraImage: UIImage?
    
    @State private var notes = ""
    @State private var calories = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var weight = ""
    @State private var selectedCategory: MealCategory? = nil
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            Form {
                // Meal Category
                Section("Meal Type") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(MealCategory.allCases, id: \.self) { category in
                                CategoryButton(
                                    category: category,
                                    isSelected: selectedCategory == category
                                ) {
                                    selectedCategory = category
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                // Photos
                Section("Photos") {
                    HStack(spacing: 12) {
                        PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 10, matching: .images) {
                            Label("Gallery", systemImage: "photo.on.rectangle")
                                .font(.subheadline)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(10)
                        }
                        
                        Button {
                            showCamera = true
                        } label: {
                            Label("Camera", systemImage: "camera.fill")
                                .font(.subheadline)
                                .padding()
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(10)
                        }
                    }
                    
                    if !selectedImages.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(selectedImages.indices, id: \.self) { index in
                                    Image(uiImage: selectedImages[index])
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 100, height: 100)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                        .overlay(alignment: .topTrailing) {
                                            Button {
                                                selectedImages.remove(at: index)
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundStyle(.white)
                                                    .background(Circle().fill(.black.opacity(0.6)))
                                            }
                                            .padding(4)
                                        }
                                }
                            }
                        }
                    }
                }
                
                // Nutrition
                Section("Nutrition (Optional)") {
                    HStack {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        TextField("Calories", text: $calories)
                            .keyboardType(.numberPad)
                    }
                    
                    HStack {
                        Image(systemName: "p.circle.fill")
                            .foregroundStyle(.blue)
                        TextField("Protein (g)", text: $protein)
                            .keyboardType(.decimalPad)
                    }
                    
                    HStack {
                        Image(systemName: "c.circle.fill")
                            .foregroundStyle(.green)
                        TextField("Carbs (g)", text: $carbs)
                            .keyboardType(.decimalPad)
                    }
                    
                    HStack {
                        Image(systemName: "f.circle.fill")
                            .foregroundStyle(.yellow)
                        TextField("Fat (g)", text: $fat)
                            .keyboardType(.decimalPad)
                    }
                }
                
                // Notes and Weight
                Section("Details") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                    
                    TextField("Weight for today (kg)", text: $weight)
                        .keyboardType(.decimalPad)
                }
                
                // XP Preview
                if selectedImages.count > 0 || !calories.isEmpty || !notes.isEmpty {
                    Section {
                        HStack {
                            Text("💫 You'll earn XP:")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("+\(calculateXP()) XP")
                                .font(.headline)
                                .foregroundStyle(.yellow)
                        }
                    }
                }
            }
            .navigationTitle("Add Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await saveItem()
                        }
                    }
                    .disabled(selectedImages.isEmpty || isLoading)
                    .fontWeight(.bold)
                }
            }
            .onChange(of: selectedPhotos) { _, _ in
                Task { await loadPhotos() }
            }
            .onChange(of: cameraImage) { _, newImage in
                if let image = newImage {
                    selectedImages.append(image)
                    cameraImage = nil
                }
            }
            .sheet(isPresented: $showCamera) {
                ImagePicker(image: $cameraImage, sourceType: .camera)
            }
            .overlay {
                if isLoading {
                    ZStack {
                        Color.black.opacity(0.4)
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(.white)
                    }
                    .ignoresSafeArea()
                }
            }
        }
    }
    
    private func loadPhotos() async {
        for item in selectedPhotos {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                selectedImages.append(image)
            }
        }
        selectedPhotos.removeAll()
    }
    
    private func calculateXP() -> Int {
        var xp = 10 // Base XP
        if !selectedImages.isEmpty { xp += 15 }
        if !calories.isEmpty { xp += 15 }
        if !notes.isEmpty { xp += 5 }
        if !weight.isEmpty { xp += 20 }
        return xp
    }
    
    private func saveItem() async {
        isLoading = true
        
        let nutrition = NutritionInfo(
            calories: Double(calories),
            protein: Double(protein),
            carbs: Double(carbs),
            fat: Double(fat)
        )
        
        await viewModel.addItem(
            photos: selectedImages,
            notes: notes.isEmpty ? nil : notes,
            weight: Double(weight),
            category: selectedCategory,
            nutrition: (calories.isEmpty && protein.isEmpty && carbs.isEmpty && fat.isEmpty) ? nil : nutrition
        )
        
        isLoading = false
        dismiss()
    }
}

struct CategoryButton: View {
    let category: MealCategory
    let isSelected: Bool
    let action: () -> Void
    
    var color: Color {
        switch category.color {
        case "orange": return .orange
        case "yellow": return .yellow
        case "purple": return .purple
        case "pink": return .pink
        default: return .blue
        }
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(category.emoji)
                    .font(.system(size: 40))
                
                Text(category.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(width: 80, height: 90)
            .background(
                RoundedRectangle(cornerRadius: 15)
                    .fill(isSelected ? color.opacity(0.3) : Color.gray.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15)
                            .stroke(isSelected ? color : Color.clear, lineWidth: 3)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Camera ImagePicker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    let sourceType: UIImagePickerController.SourceType
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.image = image
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
