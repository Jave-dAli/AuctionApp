//
//  ContentView.swift
//  AuctionApp
//
//  Created by AGHA on 28/11/2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "hammer.fill")
                .imageScale(.large)
                .foregroundColor(Color(red: 0.76, green: 0.58, blue: 0.27))
            Text("AuctionApp")
        }
        .padding()
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
