import UIKit
import RGCxrKit

class ViewController: UIViewController {
    
    private var discoveredDevices: [RGCxrPeripheral] = []
    private var selectedDevice: RGCxrPeripheral?
    private let audioManager = GlassesAudioManager.shared
    private var isConnected = false
    
    // MARK: - UI
    
    private lazy var scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.showsVerticalScrollIndicator = false
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()
    
    private lazy var contentView: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var logoContainer: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var logoImageView: UIView = {
        let v = UIView()
        v.backgroundColor = .systemBlue.withAlphaComponent(0.1)
        v.layer.cornerRadius = 30
        v.translatesAutoresizingMaskIntoConstraints = false
        
        let emoji = UILabel()
        emoji.text = "🎧"
        emoji.font = .systemFont(ofSize: 32)
        emoji.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(emoji)
        NSLayoutConstraint.activate([
            emoji.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            emoji.centerYAnchor.constraint(equalTo: v.centerYAnchor)
        ])
        return v
    }()
    
    private lazy var logoLabel: UILabel = {
        let l = UILabel()
        l.text = "AirCaps"
        l.font = .systemFont(ofSize: 32, weight: .bold)
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var subtitleLabel: UILabel = {
        let l = UILabel()
        l.text = "for Rokid Glasses"
        l.font = .systemFont(ofSize: 15, weight: .regular)
        l.textColor = .secondaryLabel
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var statusCard: UIView = {
        let v = UIView()
        v.backgroundColor = .secondarySystemBackground
        v.layer.cornerRadius = 16
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var statusDot: UIView = {
        let v = UIView()
        v.backgroundColor = .systemGray
        v.layer.cornerRadius = 6
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var statusTitleLabel: UILabel = {
        let l = UILabel()
        l.text = "Status"
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var statusLabel: UILabel = {
        let l = UILabel()
        l.text = "Not Connected"
        l.font = .systemFont(ofSize: 17, weight: .semibold)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var connectedDeviceLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 13)
        l.textColor = .secondaryLabel
        l.isHidden = true
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var scanCard: UIView = {
        let v = UIView()
        v.backgroundColor = .secondarySystemBackground
        v.layer.cornerRadius = 16
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var scanHeaderLabel: UILabel = {
        let l = UILabel()
        l.text = "Devices"
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var scanButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("Scan", for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        b.setTitleColor(.systemBlue, for: .normal)
        b.addTarget(self, action: #selector(scanTapped), for: .touchUpInside)
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()
    
    private lazy var tableView: UITableView = {
        let t = UITableView()
        t.delegate = self
        t.dataSource = self
        t.register(DeviceCell.self, forCellReuseIdentifier: "DeviceCell")
        t.backgroundColor = .clear
        t.separatorStyle = .none
        t.isScrollEnabled = false
        t.translatesAutoresizingMaskIntoConstraints = false
        return t
    }()
    
    private lazy var emptyStateLabel: UILabel = {
        let l = UILabel()
        l.text = "Tap Scan to find nearby glasses"
        l.font = .systemFont(ofSize: 14)
        l.textColor = .tertiaryLabel
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var audioCard: UIView = {
        let v = UIView()
        v.backgroundColor = .secondarySystemBackground
        v.layer.cornerRadius = 16
        v.isHidden = true
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var audioHeaderLabel: UILabel = {
        let l = UILabel()
        l.text = "Audio Channels"
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var channelsStack: UIStackView = {
        let s = UIStackView()
        s.axis = .horizontal
        s.distribution = .fillEqually
        s.spacing = 8
        s.translatesAutoresizingMaskIntoConstraints = false
        return s
    }()
    
    private var channelViews: [ChannelMeterView] = []
    
    private lazy var transcriptCard: UIView = {
        let v = UIView()
        v.backgroundColor = .secondarySystemBackground
        v.layer.cornerRadius = 16
        v.isHidden = true
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var transcriptHeaderLabel: UILabel = {
        let l = UILabel()
        l.text = "Live Transcript"
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var transcriptLabel: UILabel = {
        let l = UILabel()
        l.numberOfLines = 0
        l.font = .systemFont(ofSize: 16)
        l.textColor = .label
        l.text = "Waiting for speech..."
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var controlsContainer: UIView = {
        let v = UIView()
        v.backgroundColor = .systemBackground
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var debugContainer: UIView = {
        let v = UIView()
        v.isHidden = true
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private lazy var debugSwitch: UISwitch = {
        let s = UISwitch()
        s.transform = CGAffineTransform(scaleX: 0.75, y: 0.75)
        s.onTintColor = .systemBlue
        s.addTarget(self, action: #selector(debugSwitchChanged), for: .valueChanged)
        s.translatesAutoresizingMaskIntoConstraints = false
        return s
    }()
    
    private lazy var debugLabel: UILabel = {
        let l = UILabel()
        l.text = "Show Audio Levels"
        l.font = .systemFont(ofSize: 13)
        l.textColor = .secondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private lazy var streamButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("Start Listening", for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        b.backgroundColor = .systemGreen
        b.setTitleColor(.white, for: .normal)
        b.layer.cornerRadius = 14
        b.addTarget(self, action: #selector(streamTapped), for: .touchUpInside)
        b.isHidden = true
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()
    
    private lazy var secondaryButtonsStack: UIStackView = {
        let s = UIStackView()
        s.axis = .horizontal
        s.distribution = .fillEqually
        s.spacing = 12
        s.isHidden = true
        s.translatesAutoresizingMaskIntoConstraints = false
        return s
    }()
    
    private lazy var forgetButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("Forget Device", for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        b.setTitleColor(.systemOrange, for: .normal)
        b.backgroundColor = .systemOrange.withAlphaComponent(0.12)
        b.layer.cornerRadius = 12
        b.addTarget(self, action: #selector(forgetTapped), for: .touchUpInside)
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()
    
    private lazy var disconnectButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("Disconnect", for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        b.setTitleColor(.systemRed, for: .normal)
        b.backgroundColor = .systemRed.withAlphaComponent(0.12)
        b.layer.cornerRadius = 12
        b.addTarget(self, action: #selector(disconnectTapped), for: .touchUpInside)
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()
    
    private var scanCardHeightConstraint: NSLayoutConstraint?
    private var tableViewHeightConstraint: NSLayoutConstraint?
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupDelegates()
        setupAudioManager()
    }
    
    // MARK: - Setup
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        // Channel meters
        let channelNames = ["FL", "FR", "RL", "RR"]
        let channelColors: [UIColor] = [.systemBlue, .systemTeal, .systemIndigo, .systemPurple]
        for i in 0..<4 {
            let meter = ChannelMeterView(name: channelNames[i], color: channelColors[i])
            channelViews.append(meter)
            channelsStack.addArrangedSubview(meter)
        }
        
        // Build hierarchy
        view.addSubview(scrollView)
        view.addSubview(controlsContainer)
        scrollView.addSubview(contentView)
        
        contentView.addSubview(logoContainer)
        logoContainer.addSubview(logoImageView)
        logoContainer.addSubview(logoLabel)
        logoContainer.addSubview(subtitleLabel)
        
        contentView.addSubview(statusCard)
        statusCard.addSubview(statusDot)
        statusCard.addSubview(statusTitleLabel)
        statusCard.addSubview(statusLabel)
        statusCard.addSubview(connectedDeviceLabel)
        
        contentView.addSubview(scanCard)
        scanCard.addSubview(scanHeaderLabel)
        scanCard.addSubview(scanButton)
        scanCard.addSubview(tableView)
        scanCard.addSubview(emptyStateLabel)
        
        contentView.addSubview(audioCard)
        audioCard.addSubview(audioHeaderLabel)
        audioCard.addSubview(channelsStack)
        
        contentView.addSubview(transcriptCard)
        transcriptCard.addSubview(transcriptHeaderLabel)
        transcriptCard.addSubview(transcriptLabel)
        
        controlsContainer.addSubview(debugContainer)
        debugContainer.addSubview(debugLabel)
        debugContainer.addSubview(debugSwitch)
        controlsContainer.addSubview(streamButton)
        controlsContainer.addSubview(secondaryButtonsStack)
        secondaryButtonsStack.addArrangedSubview(forgetButton)
        secondaryButtonsStack.addArrangedSubview(disconnectButton)
        
        scanCardHeightConstraint = scanCard.heightAnchor.constraint(equalToConstant: 140)
        tableViewHeightConstraint = tableView.heightAnchor.constraint(equalToConstant: 0)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: controlsContainer.topAnchor),
            
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            
            logoContainer.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            logoContainer.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            
            logoImageView.topAnchor.constraint(equalTo: logoContainer.topAnchor),
            logoImageView.centerXAnchor.constraint(equalTo: logoContainer.centerXAnchor),
            logoImageView.widthAnchor.constraint(equalToConstant: 60),
            logoImageView.heightAnchor.constraint(equalToConstant: 60),
            
            logoLabel.topAnchor.constraint(equalTo: logoImageView.bottomAnchor, constant: 12),
            logoLabel.centerXAnchor.constraint(equalTo: logoContainer.centerXAnchor),
            
            subtitleLabel.topAnchor.constraint(equalTo: logoLabel.bottomAnchor, constant: 4),
            subtitleLabel.centerXAnchor.constraint(equalTo: logoContainer.centerXAnchor),
            subtitleLabel.bottomAnchor.constraint(equalTo: logoContainer.bottomAnchor),
            
            statusCard.topAnchor.constraint(equalTo: logoContainer.bottomAnchor, constant: 24),
            statusCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            statusCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            statusDot.topAnchor.constraint(equalTo: statusCard.topAnchor, constant: 16),
            statusDot.leadingAnchor.constraint(equalTo: statusCard.leadingAnchor, constant: 16),
            statusDot.widthAnchor.constraint(equalToConstant: 12),
            statusDot.heightAnchor.constraint(equalToConstant: 12),
            
            statusTitleLabel.centerYAnchor.constraint(equalTo: statusDot.centerYAnchor),
            statusTitleLabel.leadingAnchor.constraint(equalTo: statusDot.trailingAnchor, constant: 8),
            
            statusLabel.topAnchor.constraint(equalTo: statusTitleLabel.bottomAnchor, constant: 8),
            statusLabel.leadingAnchor.constraint(equalTo: statusCard.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: statusCard.trailingAnchor, constant: -16),
            
            connectedDeviceLabel.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 4),
            connectedDeviceLabel.leadingAnchor.constraint(equalTo: statusCard.leadingAnchor, constant: 16),
            connectedDeviceLabel.bottomAnchor.constraint(equalTo: statusCard.bottomAnchor, constant: -16),
            
            scanCard.topAnchor.constraint(equalTo: statusCard.bottomAnchor, constant: 16),
            scanCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            scanCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            scanCardHeightConstraint!,
            
            scanHeaderLabel.topAnchor.constraint(equalTo: scanCard.topAnchor, constant: 16),
            scanHeaderLabel.leadingAnchor.constraint(equalTo: scanCard.leadingAnchor, constant: 16),
            
            scanButton.centerYAnchor.constraint(equalTo: scanHeaderLabel.centerYAnchor),
            scanButton.trailingAnchor.constraint(equalTo: scanCard.trailingAnchor, constant: -16),
            
            tableView.topAnchor.constraint(equalTo: scanHeaderLabel.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: scanCard.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: scanCard.trailingAnchor),
            tableViewHeightConstraint!,
            
            emptyStateLabel.centerXAnchor.constraint(equalTo: scanCard.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: scanCard.centerYAnchor, constant: 10),
            
            audioCard.topAnchor.constraint(equalTo: scanCard.bottomAnchor, constant: 16),
            audioCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            audioCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            audioHeaderLabel.topAnchor.constraint(equalTo: audioCard.topAnchor, constant: 16),
            audioHeaderLabel.leadingAnchor.constraint(equalTo: audioCard.leadingAnchor, constant: 16),
            
            channelsStack.topAnchor.constraint(equalTo: audioHeaderLabel.bottomAnchor, constant: 16),
            channelsStack.leadingAnchor.constraint(equalTo: audioCard.leadingAnchor, constant: 16),
            channelsStack.trailingAnchor.constraint(equalTo: audioCard.trailingAnchor, constant: -16),
            channelsStack.bottomAnchor.constraint(equalTo: audioCard.bottomAnchor, constant: -16),
            channelsStack.heightAnchor.constraint(equalToConstant: 80),
            
            transcriptCard.topAnchor.constraint(equalTo: audioCard.bottomAnchor, constant: 16),
            transcriptCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            transcriptCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            transcriptCard.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
            
            transcriptHeaderLabel.topAnchor.constraint(equalTo: transcriptCard.topAnchor, constant: 16),
            transcriptHeaderLabel.leadingAnchor.constraint(equalTo: transcriptCard.leadingAnchor, constant: 16),
            
            transcriptLabel.topAnchor.constraint(equalTo: transcriptHeaderLabel.bottomAnchor, constant: 12),
            transcriptLabel.leadingAnchor.constraint(equalTo: transcriptCard.leadingAnchor, constant: 16),
            transcriptLabel.trailingAnchor.constraint(equalTo: transcriptCard.trailingAnchor, constant: -16),
            transcriptLabel.bottomAnchor.constraint(equalTo: transcriptCard.bottomAnchor, constant: -16),
            
            controlsContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controlsContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            controlsContainer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            
            debugContainer.topAnchor.constraint(equalTo: controlsContainer.topAnchor, constant: 12),
            debugContainer.centerXAnchor.constraint(equalTo: controlsContainer.centerXAnchor),
            
            debugLabel.leadingAnchor.constraint(equalTo: debugContainer.leadingAnchor),
            debugLabel.centerYAnchor.constraint(equalTo: debugContainer.centerYAnchor),
            
            debugSwitch.leadingAnchor.constraint(equalTo: debugLabel.trailingAnchor, constant: 8),
            debugSwitch.trailingAnchor.constraint(equalTo: debugContainer.trailingAnchor),
            debugSwitch.centerYAnchor.constraint(equalTo: debugContainer.centerYAnchor),
            debugContainer.heightAnchor.constraint(equalToConstant: 30),
            
            streamButton.topAnchor.constraint(equalTo: debugContainer.bottomAnchor, constant: 12),
            streamButton.leadingAnchor.constraint(equalTo: controlsContainer.leadingAnchor, constant: 20),
            streamButton.trailingAnchor.constraint(equalTo: controlsContainer.trailingAnchor, constant: -20),
            streamButton.heightAnchor.constraint(equalToConstant: 54),
            
            secondaryButtonsStack.topAnchor.constraint(equalTo: streamButton.bottomAnchor, constant: 12),
            secondaryButtonsStack.leadingAnchor.constraint(equalTo: controlsContainer.leadingAnchor, constant: 20),
            secondaryButtonsStack.trailingAnchor.constraint(equalTo: controlsContainer.trailingAnchor, constant: -20),
            secondaryButtonsStack.bottomAnchor.constraint(equalTo: controlsContainer.bottomAnchor, constant: -8),
            secondaryButtonsStack.heightAnchor.constraint(equalToConstant: 44),
        ])
        
        updateUI()
    }
    
    private func setupDelegates() {
        RGCxrKit.shared.addScanDelegate(self)
        RGCxrKit.shared.addConnectionDelegate(self)
        RGCxrKit.shared.addDataDelegate(self)
        print("📱 ViewController registered as data delegate")
    }
    
    private func setupAudioManager() {
        audioManager.setup()
        
        audioManager.onTranscript = { [weak self] text in
            DispatchQueue.main.async {
                self?.transcriptLabel.text = text.isEmpty ? "Waiting for speech..." : text
            }
        }
        
        audioManager.onChannelAmplitudes = { [weak self] amps in
            DispatchQueue.main.async {
                for amp in amps where amp.channel < (self?.channelViews.count ?? 0) {
                    self?.channelViews[amp.channel].setLevel(amp.rms)
                }
            }
        }
        
        audioManager.onSonioxReady = { [weak self] in
            DispatchQueue.main.async {
                self?.updateStatus("Ready", color: .systemGreen)
            }
        }
    }
    
    // MARK: - UI Updates
    
    private func updateStatus(_ text: String, color: UIColor) {
        statusLabel.text = text
        statusDot.backgroundColor = color
    }
    
    private func updateUI() {
        scanCard.isHidden = isConnected
        
        if isConnected, let device = selectedDevice {
            connectedDeviceLabel.text = "👓 \(device.serialNumber)"
            connectedDeviceLabel.isHidden = false
        } else {
            connectedDeviceLabel.isHidden = true
        }
        
        streamButton.isHidden = !isConnected
        secondaryButtonsStack.isHidden = !isConnected
        debugContainer.isHidden = !isConnected
        
        if !isConnected {
            audioCard.isHidden = true
            transcriptCard.isHidden = true
        }
        
        updateTableViewHeight()
    }
    
    private func updateTableViewHeight() {
        let rowHeight: CGFloat = 56
        let count = CGFloat(discoveredDevices.count)
        let height = count * rowHeight
        tableViewHeightConstraint?.constant = height
        scanCardHeightConstraint?.constant = max(140, 50 + height)
        emptyStateLabel.isHidden = !discoveredDevices.isEmpty
        
        UIView.animate(withDuration: 0.25) {
            self.view.layoutIfNeeded()
        }
    }
    
    // MARK: - Actions
    
    @objc private func scanTapped() {
        discoveredDevices.removeAll()
        tableView.reloadData()
        updateTableViewHeight()
        updateStatus("Scanning...", color: .systemBlue)
        
        scanButton.isEnabled = false
        scanButton.setTitle("Scanning...", for: .normal)
        
        RGCxrKit.shared.startScan()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            RGCxrKit.shared.stopScan()
            self.scanButton.isEnabled = true
            self.scanButton.setTitle("Scan", for: .normal)
            
            if self.discoveredDevices.isEmpty && !self.isConnected {
                self.updateStatus("No devices found", color: .systemGray)
            }
        }
    }
    
    @objc private func streamTapped() {
        print("📱 Connection status: \(RGCxrKit.shared.connectionStatus.rawValue)")
        print("📱 Connected device: \(RGCxrKit.shared.connectedPeripheral?.serialNumber ?? "none")")
        
        if audioManager.isStreaming {
            audioManager.stop()
            streamButton.setTitle("Start Listening", for: .normal)
            streamButton.backgroundColor = .systemGreen
            transcriptLabel.text = "Waiting for speech..."
            transcriptCard.isHidden = true
            updateStatus("Connected", color: .systemGreen)
        } else {
            audioManager.start(config: SonioxConfig())
            streamButton.setTitle("Stop Listening", for: .normal)
            streamButton.backgroundColor = .systemRed
            transcriptCard.isHidden = false
            updateStatus("Listening...", color: .systemGreen)
        }
    }
    
    @objc private func debugSwitchChanged() {
        audioManager.testMode = debugSwitch.isOn
        audioCard.isHidden = !debugSwitch.isOn
    }
    
    @objc private func disconnectTapped() {
        audioManager.stop()
        RGCxrKit.shared.cancelConnect {
            print("Disconnected")
        }
    }
    
    @objc private func forgetTapped() {
        guard let device = selectedDevice else { return }
        
        let alert = UIAlertController(
            title: "Forget Device",
            message: "Remove \(device.serialNumber) from paired devices? You'll need to pair again.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Forget", style: .destructive) { [weak self] _ in
            self?.forgetDevice(device)
        })
        
        present(alert, animated: true)
    }
    
    private func forgetDevice(_ device: RGCxrPeripheral) {
        audioManager.stop()
        RGCxrKit.shared.cancelConnect { [weak self] in
            DispatchQueue.main.async {
                self?.removePairedDevice(device.serialNumber)
                self?.selectedDevice = nil
                self?.isConnected = false
                self?.updateStatus("Device forgotten", color: .systemOrange)
                self?.updateUI()
            }
        }
    }
    
    private func removePairedDevice(_ serialNumber: String) {
        var paired = UserDefaults.standard.stringArray(forKey: "paired") ?? []
        paired.removeAll { $0 == serialNumber }
        UserDefaults.standard.set(paired, forKey: "paired")
    }
    
    private func isPaired(_ serialNumber: String) -> Bool {
        let paired = UserDefaults.standard.stringArray(forKey: "paired") ?? []
        return paired.contains(serialNumber)
    }
    
    private func connectTo(_ device: RGCxrPeripheral) {
        selectedDevice = device
        updateStatus("Connecting...", color: .systemYellow)
        
        guard let auth = Bundle.main.urls(forResourcesWithExtension: "lc", subdirectory: nil)?.first.flatMap({ try? Data(contentsOf: $0) }) else {
            updateStatus("Missing license", color: .systemRed)
            return
        }
        
        let secret = "28a3a6c0-d86c-11f0-961e-043f72fdb9c8".replacingOccurrences(of: "-", with: "")
        let paired = UserDefaults.standard.stringArray(forKey: "paired") ?? []
        
        RGCxrKit.shared.connect(to: device.serialNumber, new: !paired.contains(device.serialNumber), snEncryptContent: auth, clientSecret: secret)
    }
}

// MARK: - RGCxrScanDelegate

extension ViewController: RGCxrScanDelegate {
    func onPeripheralsChanged(new: RGCxrPeripheral, all: [RGCxrPeripheral]) {
        discoveredDevices = all
        DispatchQueue.main.async {
            self.tableView.reloadData()
            self.updateTableViewHeight()
            self.updateStatus("Found \(all.count) device\(all.count == 1 ? "" : "s")", color: .systemBlue)
        }
    }
}

// MARK: - RGCxrConnectionDelegate

extension ViewController: RGCxrConnectionDelegate {
    func onConnectionStatusChanged(old: RGCxrConnectionStatus, new: RGCxrConnectionStatus) {
        DispatchQueue.main.async {
            switch new {
            case .idle:
                self.isConnected = false
                self.updateStatus("Disconnected", color: .systemGray)
                self.updateUI()
            case .bleConnecting, .bleReconnecting:
                self.updateStatus("Connecting...", color: .systemYellow)
            case .bleConnected:
                self.updateStatus("Establishing connection...", color: .systemYellow)
            case .socketConnectd:
                self.isConnected = true
                self.updateStatus("Connected", color: .systemGreen)
                self.updateUI()
                
                // Re-register data delegate after connection
                // RGCxrKit.shared.addDataDelegate(self.audioManager)
                print("📱 Re-registered audioManager as data delegate after connection")
                
                if let sn = self.selectedDevice?.serialNumber {
                    var p = UserDefaults.standard.stringArray(forKey: "paired") ?? []
                    if !p.contains(sn) {
                        p.append(sn)
                        UserDefaults.standard.set(p, forKey: "paired")
                    }
                }
            @unknown default: break
            }
        }
    }
    
    func onConnectionError(_ error: RGCxrConnectionError) {
        DispatchQueue.main.async {
            self.isConnected = false
            self.updateStatus("Connection failed", color: .systemRed)
            self.updateUI()
        }
    }
}

// MARK: - RGCxrDataDelegate

extension ViewController: RGCxrDataDelegate {
    func onDataNotify(_ model: RGCxrDataResponse) {
        print("📱 [VC] onDataNotify: cmd=\(model.cmd) subCmd=\(model.subCmd)")
        // Forward to audio manager
        audioManager.onDataNotify(model)
    }
    
    func onStreamReceived(_ model: RGCxrStreamResponse) {
        print("📱 [VC] onStreamReceived: cmd=\(model.cmd) bytes=\(model.streamData?.count ?? -1)")
        // Forward to audio manager
        audioManager.onStreamReceived(model)
    }
    
    func onStartAudioStream(codec: Int32, type: String) {
        print("📱 [VC] onStartAudioStream")
    }
    
    func onAudioStream(data: Data) {
        print("📱 [VC] onAudioStream: \(data.count) bytes")
    }
    
    func onARTCFrame(data: Data) {
        print("📱 [VC] onARTCFrame")
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension ViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        discoveredDevices.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "DeviceCell", for: indexPath) as! DeviceCell
        let device = discoveredDevices[indexPath.row]
        cell.configure(serialNumber: device.serialNumber, isPaired: isPaired(device.serialNumber))
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        connectTo(discoveredDevices[indexPath.row])
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 56
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let device = discoveredDevices[indexPath.row]
        guard isPaired(device.serialNumber) else { return nil }
        
        let forgetAction = UIContextualAction(style: .destructive, title: "Forget") { [weak self] _, _, completion in
            self?.removePairedDevice(device.serialNumber)
            tableView.reloadRows(at: [indexPath], with: .automatic)
            completion(true)
        }
        forgetAction.backgroundColor = .systemOrange
        
        return UISwipeActionsConfiguration(actions: [forgetAction])
    }
}

// MARK: - DeviceCell

class DeviceCell: UITableViewCell {
    
    private let containerView: UIView = {
        let v = UIView()
        v.backgroundColor = .tertiarySystemBackground
        v.layer.cornerRadius = 12
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private let iconView: UIView = {
        let v = UIView()
        v.backgroundColor = .systemBlue.withAlphaComponent(0.1)
        v.layer.cornerRadius = 16
        v.translatesAutoresizingMaskIntoConstraints = false
        
        let emoji = UILabel()
        emoji.text = "👓"
        emoji.font = .systemFont(ofSize: 16)
        emoji.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(emoji)
        NSLayoutConstraint.activate([
            emoji.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            emoji.centerYAnchor.constraint(equalTo: v.centerYAnchor)
        ])
        return v
    }()
    
    private let nameLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 15, weight: .medium)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private let pairedBadge: UIView = {
        let v = UIView()
        v.backgroundColor = .systemGreen.withAlphaComponent(0.15)
        v.layer.cornerRadius = 10
        v.translatesAutoresizingMaskIntoConstraints = false
        
        let l = UILabel()
        l.text = "Paired"
        l.font = .systemFont(ofSize: 11, weight: .semibold)
        l.textColor = .systemGreen
        l.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(l)
        NSLayoutConstraint.activate([
            l.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            l.centerYAnchor.constraint(equalTo: v.centerYAnchor)
        ])
        return v
    }()
    
    private let chevron: UIImageView = {
        let iv = UIImageView(image: UIImage(systemName: "chevron.right"))
        iv.tintColor = .tertiaryLabel
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        backgroundColor = .clear
        selectionStyle = .none
        
        contentView.addSubview(containerView)
        containerView.addSubview(iconView)
        containerView.addSubview(nameLabel)
        containerView.addSubview(pairedBadge)
        containerView.addSubview(chevron)
        
        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            
            iconView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            iconView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 32),
            iconView.heightAnchor.constraint(equalToConstant: 32),
            
            nameLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            nameLabel.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            
            chevron.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            chevron.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 12),
            
            pairedBadge.trailingAnchor.constraint(equalTo: chevron.leadingAnchor, constant: -8),
            pairedBadge.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            pairedBadge.widthAnchor.constraint(equalToConstant: 52),
            pairedBadge.heightAnchor.constraint(equalToConstant: 20),
        ])
    }
    
    func configure(serialNumber: String, isPaired: Bool) {
        nameLabel.text = serialNumber
        pairedBadge.isHidden = !isPaired
    }
    
    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        UIView.animate(withDuration: 0.15) {
            self.containerView.backgroundColor = highlighted ? .quaternarySystemFill : .tertiarySystemBackground
        }
    }
}

// MARK: - ChannelMeterView

class ChannelMeterView: UIView {
    
    private let nameLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 11, weight: .semibold)
        l.textColor = .secondaryLabel
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private let meterBackground: UIView = {
        let v = UIView()
        v.backgroundColor = .systemGray5
        v.layer.cornerRadius = 6
        v.clipsToBounds = true
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private let meterFill: UIView = {
        let v = UIView()
        v.layer.cornerRadius = 6
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()
    
    private let valueLabel: UILabel = {
        let l = UILabel()
        l.font = .monospacedDigitSystemFont(ofSize: 10, weight: .medium)
        l.textColor = .tertiaryLabel
        l.textAlignment = .center
        l.text = "0.000"
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    
    private var fillHeightConstraint: NSLayoutConstraint?
    private let meterColor: UIColor
    
    init(name: String, color: UIColor) {
        self.meterColor = color
        super.init(frame: .zero)
        nameLabel.text = name
        meterFill.backgroundColor = color
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        addSubview(nameLabel)
        addSubview(meterBackground)
        addSubview(valueLabel)
        meterBackground.addSubview(meterFill)
        
        fillHeightConstraint = meterFill.heightAnchor.constraint(equalToConstant: 0)
        
        NSLayoutConstraint.activate([
            nameLabel.topAnchor.constraint(equalTo: topAnchor),
            nameLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            
            meterBackground.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 8),
            meterBackground.centerXAnchor.constraint(equalTo: centerXAnchor),
            meterBackground.widthAnchor.constraint(equalToConstant: 36),
            meterBackground.heightAnchor.constraint(equalToConstant: 44),
            
            meterFill.leadingAnchor.constraint(equalTo: meterBackground.leadingAnchor),
            meterFill.trailingAnchor.constraint(equalTo: meterBackground.trailingAnchor),
            meterFill.bottomAnchor.constraint(equalTo: meterBackground.bottomAnchor),
            fillHeightConstraint!,
            
            valueLabel.topAnchor.constraint(equalTo: meterBackground.bottomAnchor, constant: 4),
            valueLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            valueLabel.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }
    
    func setLevel(_ rms: Float) {
        let heightPercent = min(rms * 2.5, 1.0)
        valueLabel.text = String(format: "%.3f", rms)
        
        UIView.animate(withDuration: 0.08) {
            self.fillHeightConstraint?.constant = CGFloat(heightPercent) * 44
            self.layoutIfNeeded()
        }
        
        let color: UIColor
        if rms > 0.35 {
            color = .systemRed
        } else if rms > 0.15 {
            color = .systemOrange
        } else {
            color = meterColor
        }
        
        UIView.animate(withDuration: 0.15) {
            self.meterFill.backgroundColor = color
        }
    }
}
