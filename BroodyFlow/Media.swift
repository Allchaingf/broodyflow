//
//  Media.swift
//  BroodyFlow
//
//  Local image storage (Documents dir) + UIImagePickerController wrapper.
//  Photos are stored on disk; models keep only the filename.
//

import SwiftUI
import UIKit

// MARK: - Image store

enum ImageStore {
    private static var dir: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = base.appendingPathComponent("BFImages", isDirectory: true)
        if !FileManager.default.fileExists(atPath: folder.path) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    @discardableResult
    static func save(_ image: UIImage) -> String? {
        let name = UUID().uuidString + ".jpg"
        let url = dir.appendingPathComponent(name)
        guard let data = image.jpegData(compressionQuality: 0.7) else { return nil }
        do {
            try data.write(to: url)
            return name
        } catch {
            return nil
        }
    }

    static func load(_ name: String?) -> UIImage? {
        guard let name = name else { return nil }
        let url = dir.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func delete(_ name: String?) {
        guard let name = name else { return }
        let url = dir.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
    }
}

// MARK: - Image picker

struct ImagePicker: UIViewControllerRepresentable {
    enum Source { case camera, library }
    var source: Source = .library
    var onPick: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        if source == .camera, UIImagePickerController.isSourceTypeAvailable(.camera) {
            picker.sourceType = .camera
        } else {
            picker.sourceType = .photoLibrary
        }
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.onPick(img)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Photo capture field (camera / library)

struct PhotoField: View {
    var title: String
    @Binding var imageName: String?

    @State private var showSheet = false
    @State private var showPicker = false
    @State private var source: ImagePicker.Source = .library

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.bfCaption()).foregroundColor(BF.textSecondary)
            Button {
                showSheet = true
            } label: {
                ZStack {
                    StoredImageView(name: imageName, height: 150)
                    if imageName == nil {
                        VStack(spacing: 6) {
                            Image(systemName: "camera.fill").font(.system(size: 24)).foregroundColor(BF.primary)
                            Text("Add photo").font(.bfCaption()).foregroundColor(BF.primary)
                        }
                    } else {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(Circle().fill(Color.black.opacity(0.4)))
                                    .padding(8)
                            }
                        }
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
        .actionSheet(isPresented: $showSheet) {
            ActionSheet(title: Text("Add a photo"), buttons: [
                .default(Text("Take Photo")) { source = .camera; showPicker = true },
                .default(Text("Choose from Library")) { source = .library; showPicker = true },
                imageName != nil ? .destructive(Text("Remove Photo")) {
                    ImageStore.delete(imageName); imageName = nil
                } : nil,
                .cancel()
            ].compactMap { $0 })
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker(source: source) { img in
                if let name = ImageStore.save(img) {
                    ImageStore.delete(imageName)
                    imageName = name
                }
            }
        }
    }
}

// MARK: - Stored image view

struct StoredImageView: View {
    let name: String?
    var height: CGFloat = 160
    var cornerRadius: CGFloat = 16

    var body: some View {
        Group {
            if let img = ImageStore.load(name) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    BF.bgSoft
                    VStack(spacing: 6) {
                        Image(systemName: "photo.fill")
                            .font(.system(size: 26))
                            .foregroundColor(BF.textMuted)
                        Text("No photo")
                            .font(.bfCaption())
                            .foregroundColor(BF.textMuted)
                    }
                }
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipped()
        .cornerRadius(cornerRadius)
    }
}
