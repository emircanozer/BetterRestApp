//
//  ContentView.swift
//  BetterRestApp3
//
//  Created by Emircan Özer on 5.05.2024.
//
import CoreML
import SwiftUI

struct ContentView: View {
    
    // uyanma saati uyumak istediği süre ve kahve verilerini kullanıcıdan alıp uygun uyku saatini ml bize verecek
    @State private var wakeUp = Date.now //uyanma saati
    @State private var sleepAmount = 8.0 //uyumak istediği süre
    @State private var coffeeAmount = 1 // kahve
    //alert için
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var showingAlert = false
    var body: some View {
        NavigationStack {
            //form kullanımı iyidir her view ayrı bir satırda gözükür
            Form {
                Text("When do you want to wake up?")
                    .font(.headline)

                //Kullanıcının uyanmak istediği saati seçmesi için bir DatePicker ekleniyor. Seçilen tarih, wakeUp değişkenine atanıyor
                DatePicker("Please enter a time", selection: $wakeUp, displayedComponents: .hourAndMinute)
                    .labelsHidden()

                Text("Desired amount of sleep")
                    .font(.headline)
                
                // uyumak istediği süre
                Stepper("\(sleepAmount.formatted()) hours", value: $sleepAmount, in: 4...12, step: 0.25)
                
                Text("Daily coffee intake")
                    .font(.headline)
                
                // kahve sayısı
                Stepper("\(coffeeAmount) cup(s)", value: $coffeeAmount, in: 1...20)
                
                    .alert(alertTitle, isPresented: $showingAlert) {
                        Button("OK") { }
                    } message: {
                        Text(alertMessage)
                    }
                
            }
            .navigationTitle("BetterRest")
            // bar'a bir buton ekledik actionlu
            .toolbar {
                Button("Calculate", action: calculateBedtime)
            }
        }
      
    }
    // ml tarafından hesaplanan uygun uyuma saati
    func calculateBedtime() {
        do {
            let config = MLModelConfiguration()
            //Bu model instance, tüm verilemizi okuyan ve tahmin çıktısı verecek olan şeydir.SleepCalculator sol tarafta eklediğimiz dosyadan gelen sınıf
            let model = try SleepCalculator(configuration: config)

            //dateComponents kullanılmasının temel nedeni,kullanıcının seçtiği wakeUp tarihini saat ve dakika bileşenlerine ayırmak ve CoreML modeline uygun bir giriş sağlamaktır. Bu sayede CoreML modeli, uygun uyku saati hesaplamak için gerekli olan saat ve dakika bilgilerine sahip olabilir.
            let components = Calendar.current.dateComponents([.hour, .minute], from: wakeUp)
            let hour = (components.hour ?? 0) * 60 * 60
            let minute = (components.minute ?? 0) * 60
            
            //Bir sonraki adım, değerlerimizi Core ML’ye beslemek ve ne çıkacağını görmektir. Bu, modelimizin prediction() methodu kullanılarak yapılır. Bu method, bir tahminde bulunmak için gereken uyanma süresi, tahmini uyku ve kahve miktarı değerlerini ister ve bunların bazıları Int64 bazıları da Double değerleri olarak sağlanır. hour ve minute saniye olarak hesapladık, bu yüzden göndermeden önce bunları toplayacağız.
            
            let prediction = try model.prediction(wake: Double(Int64(hour+minute)), estimatedSleep: sleepAmount, coffee: Double(Int64(coffeeAmount)))
            
            //prediction artık kullanıcıların ne kadar uykuya ihtiyaç duyduklarını içeriyor. Bu Core ML algoritması tarafından dinamik olarak hesaplanan bir değerdir
            
            
            let sleepTime = wakeUp - prediction.actualSleep
            alertTitle = "Your ideal bedtime is…"
            alertMessage = sleepTime.formatted(date: .omitted, time: .shortened)
            
            
        } catch {
            alertTitle = "Error"
            alertMessage = "Sorry, there was a problem calculating your bedtime."
        }
        showingAlert = true
        
        
        
    }
}

#Preview {
    ContentView()
}


//Modelimizi aşağıdaki alanları içeren bir CSV dosyası ile eğittik:

//“wake”: kullanıcının ne zaman uyanmak istediği. Bu gece yarısından itibaren saniye sayısı olarak ifade edilir. Bu nedenle sabah 8:00 , 8x60x60 = 28800 olur.
//“estimatedSleep”: kullanıcının kabaca ne kadar uyumak istediği, çeyreklik artışlarla 4’ten 12’ye kadar değerler olarak saklanır.
//“coffee”: kullanıcının günde kaç fincan kahve içtiği.
//Dolayısıyla modelimizden bir tahmin elde etmek için bu değerleri doldurmamız gerekir.


// date components datei istediğimiz bileşenlere ayırmak için kullanılır ayırdığımız bileşenleri de core ml e gönderdk


//Core ML modeli genellikle sayısal verilerle çalışır. Bu nedenle, tarih bilgisini sayısal bir formata dönüştürmek, modelin doğru tahminler yapabilmesi için önemlidir. Tarihi saniyeye dönüştürmek, zamanı daha doğrudan ve kapsamlı bir şekilde temsil eder. Örneğin, saat ve dakikayı saniyeye dönüştürerek, zaman aralıklarını daha kolay hesaplayabilir ve modeliniz için daha uygun bir giriş formatı sağlayabilirsiniz.
