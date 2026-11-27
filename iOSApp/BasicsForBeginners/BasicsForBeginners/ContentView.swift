
import SwiftUI
import Combine

class ApiResult<T> {
    let isSuccessful: Bool
    
    let content: T?
    
    let message: String?
    
    init(_ isSuccessful: Bool, content: T? = nil, message: String? = nil) {
        self.isSuccessful = isSuccessful
        self.content = content
        self.message = message
    }
}

class NameRequest : Decodable, Encodable {
    public var value: String = ""
    
    init(_ value: String) {
        self.value = value
    }
}

class ApiClient {
    private let baseAddress = "http://localhost:3000"
    
    func get<T : Decodable>(_ path: String, _ type : T.Type) async -> ApiResult<T> {
        guard let url = URL(string: "\(baseAddress)/\(path)") else {
            return ApiResult(false, message: "Invalid URL")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        
        do {
            let (data, res) = try await URLSession.shared.data(for: req)
            guard let httpRes = res as? HTTPURLResponse else {
                return ApiResult(false, message: "invalid response")
            }
            
            if !(200...299).contains(httpRes.statusCode) {
                return ApiResult(false, message: "Status code \(httpRes.statusCode)")
            }
            
            let content = try JSONDecoder().decode(type, from: data)
            return ApiResult(true, content: content)
        } catch {
            return ApiResult(false, message: error.localizedDescription)
        }
    }
    
    func post<T: Decodable, V : Encodable>(_ path: String, _ value: V, type: T.Type) async -> ApiResult<T> {
        guard let url = URL(string: "\(baseAddress)/\(path)") else {
            return ApiResult(false, message: "Invalid URL")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            req.httpBody = try JSONEncoder().encode(value)
            let (data, res) = try await URLSession.shared.data(for: req)
            guard let httpRes = res as? HTTPURLResponse else {
                return ApiResult(false, message: "invalid response")
            }
            
            if !(200...299).contains(httpRes.statusCode) {
                return ApiResult(false, message: "Status code \(httpRes.statusCode)")
            }
            
            let content = try JSONDecoder().decode(type, from: data)
            return ApiResult(true, content: content)
        } catch {
            return ApiResult(false, message: error.localizedDescription)
        }
    }
    
}

struct CardView<T : View> : View {
    private let heading: String
    
    private let content: T
    
    init(_ heading: String, content: () -> T) {
        self.heading = heading
        self.content = content()
    }
    
    var body : some View {
        VStack(alignment: .leading) {
            Text(heading)
                .font(.headline)
            
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.tint)
        )
    }
}

struct NameDetailsView : View {
    @State private var showAlert: Bool = false
    
    private let name: String
    
    init(_ name: String) {
        self.name = name
    }
    
    var body: some View {
        VStack {
            Text(name)
            
            Button("Say Hello") {
                showAlert = true
            }
        }
        .navigationTitle("Name details")
        .toolbar {
            ToolbarItem {
                Button {
                    print("Refreshing name")
                } label: {
                    Image(systemName: "repeat")
                }
            }
        }
        .alert("Greeting from \(name)", isPresented: $showAlert, actions: {
            Button("OK") {}
        })
    }
}

class ContentController : ObservableObject {
    @Published var names: [String] = []
    @Published var currentNameValue: String = ""
    @Published var inError = false
    @Published var error = ""
    
    private var isInitialized = false
    
    private let client = ApiClient()
    
    func addName() {
        Task {
            let res = await client.post("api/names", NameRequest(currentNameValue), type: NameRequest.self)
            if res.isSuccessful {
                names.append(res.content!.value)
            } else {
                inError = true
                error = res.message!
            }
            currentNameValue = ""
        }
    }
    
    func load() {
        if isInitialized {
            return
        }
        Task {
            let res = await client.get("api/names", [String].self)
            if res.isSuccessful {
                names = res.content!
                isInitialized = true
            } else {
                inError = true
                error = res.message!
            }
        }
    }
}

struct ContentView : View {
    @StateObject var controller = ContentController()
    
    var body: some View {
        let names = controller.names
        
        NavigationStack {
            VStack {
                ScrollView {
                    LazyVStack {
                        ForEach(names.indices, id: \.self) { index in
                            CardView("Name") {
                                HStack {
                                    Text(names[index])
                                    Spacer()
                                    NavigationLink {
                                        NameDetailsView(names[index])
                                    } label: {
                                        Text("details")
                                            .foregroundColor(.primary)
                                    }
                                }
                            }
                        }
                    }
                }
                
                Spacer()
                
                HStack {
                    TextField("Name", text: $controller.currentNameValue)
                    
                    Button {
                        controller.addName()
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .padding()
            .onAppear {
                controller.load()
            }
        }
    }
}

#Preview {
    ContentView()
}
