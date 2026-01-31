//
//  CustomTextScannerView.swift
//  Nutrition Scanner
//
//  Created by Faza Faresha Affandi on 25/01/26.
//

import SwiftUI
import AVFoundation
import Vision

struct CustomTextScannerView: UIViewRepresentable {
    var onTextDetected: (String) -> Void
    
    func makeUIView(context: Context) -> CameraPreviewView {
        let view = CameraPreviewView()
        view.onTextDetected = onTextDetected
        context.coordinator.setupCamera(with: view)
        return view
    }
    
    func updateUIView(_ uiView: CameraPreviewView, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject {
        var parent: CustomTextScannerView
        var captureSession: AVCaptureSession?
        var videoOutput: AVCaptureVideoDataOutput?
        var previewLayer: AVCaptureVideoPreviewLayer?
        var currentDevice: AVCaptureDevice?
        
        init(_ parent: CustomTextScannerView) {
            self.parent = parent
        }
        
        func setupCamera(with view: CameraPreviewView) {
            let session = AVCaptureSession()
            session.beginConfiguration()
            session.sessionPreset = .hd1280x720
            
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
                return
            }
            
            currentDevice = device
            
            do {
                let input = try AVCaptureDeviceInput(device: device)
                if session.canAddInput(input) {
                    session.addInput(input)
                }
                
                // Video output for real-time text recognition
                let output = AVCaptureVideoDataOutput()
                output.setSampleBufferDelegate(view, queue: DispatchQueue(label: "videoQueue"))
                output.alwaysDiscardsLateVideoFrames = true
                if session.canAddOutput(output) {
                    session.addOutput(output)
                }
                videoOutput = output
                
                session.commitConfiguration()
                
                // Setup preview layer
                let previewLayer = AVCaptureVideoPreviewLayer(session: session)
                previewLayer.videoGravity = .resizeAspectFill
                view.layer.insertSublayer(previewLayer, at: 0)
                view.previewLayer = previewLayer
                self.previewLayer = previewLayer
                
                // Configure device for better autofocus and exposure
                try device.lockForConfiguration()
                if device.isFocusModeSupported(.continuousAutoFocus) {
                    device.focusMode = .continuousAutoFocus
                }
                if device.isExposureModeSupported(.continuousAutoExposure) {
                    device.exposureMode = .continuousAutoExposure
                }
                if device.isAutoFocusRangeRestrictionSupported {
                    device.autoFocusRangeRestriction = .near
                }
                device.unlockForConfiguration()
                
                // Start session
                DispatchQueue.global(qos: .userInitiated).async {
                    session.startRunning()
                }
                
                captureSession = session
                view.captureDevice = device
                view.coordinatorRef = self
                
            } catch {
                print("Error setting up camera: \(error.localizedDescription)")
            }
        }
        
        func focusAt(point: CGPoint, in view: CameraPreviewView) {
            guard let device = currentDevice, let previewLayer = previewLayer else { return }
            
            // Convert tap point to camera coordinates
            let focusPoint = previewLayer.captureDevicePointConverted(fromLayerPoint: point)
            
            do {
                try device.lockForConfiguration()
                
                // Set focus
                if device.isFocusPointOfInterestSupported && device.isFocusModeSupported(.autoFocus) {
                    device.focusPointOfInterest = focusPoint
                    device.focusMode = .autoFocus
                }
                
                // Set exposure
                if device.isExposurePointOfInterestSupported && device.isExposureModeSupported(.autoExpose) {
                    device.exposurePointOfInterest = focusPoint
                    device.exposureMode = .autoExpose
                }
                
                device.unlockForConfiguration()
                
                // Show focus indicator
                view.showFocusIndicator(at: point)
                
            } catch {
                print("Error focusing camera: \(error.localizedDescription)")
            }
        }
    }
}

class CameraPreviewView: UIView, AVCaptureVideoDataOutputSampleBufferDelegate {
    var previewLayer: AVCaptureVideoPreviewLayer?
    var captureDevice: AVCaptureDevice?
    var focusIndicator: UIView?
    var coordinatorRef: CustomTextScannerView.Coordinator?
    var onTextDetected: ((String) -> Void)?
    
    // Text recognition
    private var textRecognitionRequest: VNRecognizeTextRequest?
    private var lastProcessedTime: Date = Date()
    private let processingInterval: TimeInterval = 0.5
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupTapGesture()
        setupPinchGesture()
        setupTextRecognition()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupTapGesture()
        setupPinchGesture()
        setupTextRecognition()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer?.frame = bounds
    }
    
    private func setupTextRecognition() {
        textRecognitionRequest = VNRecognizeTextRequest { [weak self] request, error in
            guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
            
            // Collect all detected text lines
            var allLines: [String] = []
            for observation in observations {
                guard let topCandidate = observation.topCandidates(1).first else { continue }
                allLines.append(topCandidate.string)
            }
            
            // Combine all lines into one text block
            let fullText = allLines.joined(separator: "\n")
            
            // DEBUG: Print what OCR captured
            print("📷 OCR CAPTURED TEXT:")
            print(fullText)
            print("=" + String(repeating: "=", count: 50))
            
            // Apply strict nutrition filter with preprocessing
            let filteredLines = NutritionTextFilter.filterNutritionLines(from: fullText)
            
            // DEBUG: Print filtered results
            print("✅ FILTERED NUTRITION LINES (\(filteredLines.count)):")
            for (index, line) in filteredLines.enumerated() {
                print("  \(index + 1). \(line)")
            }
            print("=" + String(repeating: "=", count: 50))
            
            // Only send valid nutrition lines to the analyzer
            if !filteredLines.isEmpty {
                let validNutritionText = filteredLines.joined(separator: "\n")
                DispatchQueue.main.async {
                    self?.onTextDetected?(validNutritionText)
                }
            } else {
                print("❌ NO VALID NUTRITION LINES DETECTED")
            }
        }
        
        textRecognitionRequest?.recognitionLevel = .accurate
        textRecognitionRequest?.usesLanguageCorrection = true
        textRecognitionRequest?.recognitionLanguages = ["en-US", "id-ID"]
    }
    
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        // Throttle processing
        let now = Date()
        guard now.timeIntervalSince(lastProcessedTime) >= processingInterval else { return }
        lastProcessedTime = now
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let request = textRecognitionRequest else { return }
        
        let requestHandler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right, options: [:])
        
        do {
            try requestHandler.perform([request])
        } catch {
            print("Failed to perform text recognition: \(error)")
        }
    }
    
    private func setupTapGesture() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        addGestureRecognizer(tapGesture)
    }
    
    private func setupPinchGesture() {
        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        addGestureRecognizer(pinchGesture)
    }
    
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: self)
        coordinatorRef?.focusAt(point: point, in: self)
    }
    
    private var initialZoom: CGFloat = 1.0
    
    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard let device = captureDevice else { return }
        
        if gesture.state == .began {
            initialZoom = device.videoZoomFactor
        }
        
        let minZoom: CGFloat = 1.0
        let maxZoom: CGFloat = min(device.activeFormat.videoMaxZoomFactor, 10.0)
        var newZoom = initialZoom * gesture.scale
        newZoom = min(max(newZoom, minZoom), maxZoom)
        
        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = newZoom
            device.unlockForConfiguration()
        } catch {
            print("Error zooming: \(error.localizedDescription)")
        }
    }
    
    func showFocusIndicator(at point: CGPoint) {
        // Remove existing indicator
        focusIndicator?.removeFromSuperview()
        
        // Create new focus indicator
        let indicator = UIView(frame: CGRect(x: 0, y: 0, width: 80, height: 80))
        indicator.center = point
        indicator.layer.borderColor = UIColor.systemYellow.cgColor
        indicator.layer.borderWidth = 2
        indicator.layer.cornerRadius = 4
        indicator.backgroundColor = .clear
        
        addSubview(indicator)
        focusIndicator = indicator
        
        // Animate focus indicator
        indicator.alpha = 0
        indicator.transform = CGAffineTransform(scaleX: 1.5, y: 1.5)
        
        UIView.animate(withDuration: 0.3, animations: {
            indicator.alpha = 1
            indicator.transform = .identity
        }) { _ in
            UIView.animate(withDuration: 0.3, delay: 0.5, options: [], animations: {
                indicator.alpha = 0
            }) { _ in
                indicator.removeFromSuperview()
            }
        }
    }
}
