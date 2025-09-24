Solution overview
==================
==================

BluetoothManager
================
Bluetooth can be complicated protocol with a lot of implementation details. so I chose to make a strict separation between the BluetoohManager(have reference to the BLE framework) and the rest of the app (doesnt have any reference to the BLE)

this way we can benfit from development speed, testable component, and safety. 

to deminstrate the concept, Ive created a Mock object for the bluetooth manager, this mock is used by the swift preview, can be used for unit testing, and you can see that the client is fully functional without worry about bluetooth server




realtime behaviour 
===================
in order to have an up-to-date  UI, ive implemented a timer that will do scan operations periodically. 
device that are no longer received - are removed from the list, new ones will be added, and existing will be updated with "last seen" timestamp

Bluetooth Echo server 
=====================

I chose to implement the send message, and indeed, there is no build-in on mac, however, implemtation is easy and added to this project 


challenges
==========
==========
1. keeping the Model up to date
maintaining the list of active devices is a bit tricky: BLE provides a callback when a device is found, but: 
    - we get a callback per device, so you never know when the callback stops
    - if a device is out of range, then a callbak will simply wont arrive
    - from my tests, disconnection is also not happenning


as a result as the app will accumulate more and more bluetooth devices and no device will be removed
to solve the issue, I've created a cleanup mechanism based on "last seen" - if a device is not seen for a minute( seen = returned as a periferl of the scan callback)

2. big Bluetoothmanager object

I admit that the bluetooth manager is kinda big, I think that its definitly worth trying to split it to few separated modules with separated responsibilities - and actually I tried that. tried to splite the refresh mechanishing in to a diferent object, however, I didnt like the outcome since every operation we do is very tightly coupled with the BLE, so splitting it just made the code more complicated, so I reverted and made everything inside the Bluetooth manager. 


how to run 
==========
==========
in order to run, you need to open the project "cbt" in a xcode 16.4 (I think it can work also on lower versions) and simply run it. 

the server side is a mac application, that should be run similarly  (you can just open it in a different instance if xcode, and run)


some screenshots: 



