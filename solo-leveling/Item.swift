//
//  Item.swift
//  solo-leveling
//
//  Created by Oleg Raskin on 27/05/2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
