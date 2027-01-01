extends RefCounted
## Contacts for assets/models/firearms/rifle.glb in the unmodified prop frame.
## Wrist sockets and rows of digit landmarks are measured in millimetres.
## Row order is thumb, index, middle, ring and little. Each row follows
## the knuckle, two joints and fingertip. The last five vectors open the hand.
const Grip = preload("res://scripts/equipment/hand_grip.gd")

var stock: Grip.Contact
var support: Grip.Contact
var shoulder: Grip.Contact

func _init() -> void:
    stock = _contact(false, Basis.from_euler(Vector3(1.49599,0.1684,0.02657)),
        Vector3(69.3,-29.7,164.3), [
            Vector3(40.1,-4.4,118.4), Vector3(22.2,7.1,89.6), Vector3(-15.9,-0.7,71.9), Vector3(-30.1,-25.5,57),
            Vector3(38.4,-22.7,45), Vector3(36.4,-33.9,17.7), Vector3(33.3,-37.8,-8.4), Vector3(30.4,-36.3,-38.3),
            Vector3(46.1,-51.2,45.5), Vector3(33.5,-88.1,33.2), Vector3(3.3,-100.6,31.6), Vector3(-23.3,-82.8,31.4),
            Vector3(36.5,-63.2,63.3), Vector3(20.1,-91.5,56.3), Vector3(-8.8,-96.3,56.9), Vector3(-31.4,-75.8,56.3),
            Vector3(29.1,-73.8,77.1), Vector3(6.6,-79.3,73.9), Vector3(-11.1,-78.3,74), Vector3(-26.6,-62.6,73),
        ], [
            Vector3(0,0,-0.53), Vector3(-0.36,0.02,0.11), Vector3(0,0,0.54), Vector3(0,0,0.59), Vector3(0,0,0.68)
        ])
    support = _contact(true, Basis.from_euler(Vector3(0.08768,0.54173,1.43884)),
        Vector3(-76.6,-59.7,-168.8), [
            Vector3(-57.7,-45.6,-213.7), Vector3(-38.3,-19.4,-227.9), Vector3(-31.9,3.4,-261.3), Vector3(-19.6,6.5,-288.3),
            Vector3(14.3,-50.8,-254.2), Vector3(34.2,-34.1,-267), Vector3(33.1,-7.2,-273.8), Vector3(14.3,13.3,-280.5),
            Vector3(25.8,-54,-232.7), Vector3(41.5,-23.5,-248.9), Vector3(34.7,4.9,-254.2), Vector3(15.6,24.2,-257.9),
            Vector3(27.6,-51.1,-212.7), Vector3(40.3,-22.7,-224.4), Vector3(34.2,3.3,-230), Vector3(15.3,22.2,-233.8),
            Vector3(25.8,-43.4,-192.8), Vector3(35.3,-23.5,-201.4), Vector3(32.3,-5.9,-205), Vector3(19.1,11.2,-209.1),
        ], [
            Vector3(0,0,0.51), Vector3(0,0,-0.55), Vector3(0,0,-0.54), Vector3(0,0,-0.59), Vector3(0,0,-0.61)
        ])
    shoulder = _contact(false, Basis.from_euler(Vector3(-1.35918,2.97567,-2.97848)),
        Vector3(59.5,-30.8,-463.9), [
            Vector3(45.5,-53.9,-417.3), Vector3(14.8,-40.2,-410.3), Vector3(-23,-34.1,-396.4), Vector3(-31.5,-14.1,-374.3),
            Vector3(37.1,-33.8,-342.2), Vector3(35.7,-7.7,-328.7), Vector3(24.8,14.4,-317.2), Vector3(-3.9,23.6,-317.1),
            Vector3(37.7,-5.6,-352.8), Vector3(20.6,22.6,-333.6), Vector3(-10.2,23.2,-331.9), Vector3(-29.6,-0.4,-332.9),
            Vector3(33.4,8.8,-370.3), Vector3(5.9,22.2,-355.8), Vector3(-21.2,15.3,-356), Vector3(-31.4,-12.6,-353.9),
            Vector3(29.3,19.8,-387.5), Vector3(8,19.3,-378.7), Vector3(-9.9,18.8,-378.9), Vector3(-26.6,4.4,-377.9),
        ], [
            Vector3(-0.12,0.06,0.59), Vector3(0.27,-0.12,-0.58), Vector3(0.28,0.16,-0.79), Vector3(0.16,0.21,-0.86), Vector3(0.05,0.23,-0.94)
        ])

static func _contact(left: bool, basis: Basis, wrist: Vector3, mm: PackedVector3Array,
        opening: PackedVector3Array) -> Grip.Contact:
    for i in mm.size():
        mm[i] *= 0.001
    return Grip.Contact.new(left,Transform3D(basis,wrist*0.001),mm,opening)
