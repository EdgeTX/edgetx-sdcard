# Flights Counter Widget

A smart flight counter widget for EdgeTX that automatically tracks and counts your flights.

## What It Does

This widget automatically counts your successful flights and stores the count in Global Variable **GV9**. It knows when you've started flying and when you've landed, playing sounds to confirm each flight is logged.

**⚠️ IMPORTANT**: Do NOT use this widget if your model already uses GV9 (or GV8, when the "use GV8" option is enabled) for something else!

---

## How to Choose the Right Flight Type

When you configure the widget, you'll select a flight detection type that matches your model. Here's how to choose:

### **1. Plane with Telemetry**
✈️ **Best for**: Standard airplanes with telemetry receiver

**What it monitors**:
- Telemetry signal (confirms model is connected)
- Arm switch position
- Motor/throttle activity

**How it works**: Flight starts when all three conditions are active for 30 seconds. Flight ends when telemetry is lost (battery disconnected).

---

### **2. Plane no Telemetry**
✈️ **Best for**: Airplanes without telemetry (basic receivers)

**What it monitors**:
- Arm switch position
- Motor/throttle activity

**How it works**: Flight starts when arm switch is ON and motor is active for 30 seconds. Flight ends when arm switch turns OFF.

---

### **3. Heli [RPM]**
🚁 **Best for**: Helicopters with RPM sensor

**What it monitors**:
- Telemetry signal
- Headspeed (RPM) from "Hspd" sensor

**How it works**: Flight starts when headspeed exceeds 500 RPM. Flight ends when RPM drops below 500. Perfect for autorotation landings!

**Requires**: "Hspd" telemetry sensor configured

---

### **4. Heli [Arm]**
🚁 **Best for**: Helicopters without RPM sensor

**What it monitors**:
- Telemetry signal
- Arm switch position

**How it works**: Flight starts when telemetry is active and arm switch is ON for 30 seconds. Flight ends when telemetry is lost.

---

### **5. By Switch**
🎛️ **Best for**: Any model where you want manual control

**What it monitors**:
- Only the arm switch position

**How it works**: You control everything! Flight starts when you flip the switch ON, ends when you flip it OFF. The switch can be physical or a logical switch.

**Use case**: Great for unusual models, or when you want to manually log flights (e.g., testing, indoor flight)

---

### **6. DLG [Height]**
🪁 **Best for**: Discus Launch Gliders (hand-launched gliders)

**What it monitors**:
- Telemetry signal
- Vertical speed (detects throw)
- Altitude

**How it works**: Flight starts when it detects your launch throw (vertical speed > 8 m/s). Flight continues while altitude is above 2 meters. Flight ends when you land (altitude < 2m).

**Requires**: "Alt" (altitude) and "VSpd" (vertical speed) telemetry sensors

**Special**: Only needs 1 second of flight time (vs 30 seconds for others)

---

## Configuration Settings

- **Type**: Choose your flight detection type from above
- **Arm Switch Position**: Which switch position means "armed" (default: SF↑)
- **Motor Channel**: Which channel controls your motor (default: CH3)
- **Min flight duration**: Seconds before counting as successful flight (default: 30, range: -30 to 120; a negative value is treated as its absolute value)
- **Count above 1000 (use GV8)**: Extends the counter beyond 999. The count is GV8 × 1000 + GV9
- **Enable sounds**: Hear confirmation beeps and announcements
- **Text color**: Display color preference
- **Auto debug**: Shows detailed status when widget is enlarged

---

## Tips & Tricks

### Widget Placement
- **Designed for**: Top bar of your screen
- **Debug Mode**: Place widget in 1/2 or 1/1 size to see detailed flight status

### Sounds
- Widget plays confirmation sounds when flights are logged
- Special celebration sound every 10 flights!
- A flight ends only after the end condition holds for 8 seconds
- Sound files: `flight_logged.wav`, `flight_logged_10.wav`, `flight_ended.wav`, and `flights.wav` (played on other flight events)
- Don't like the sounds? Delete the .wav files in the widget folder
- Want custom sounds? Replace the .wav files with your own

### Viewing Flight Count
The flight count is stored in **Global Variable GV9** (Flight Mode 0). With the "use GV8" option enabled, GV8 holds the thousands (count = GV8 × 1000 + GV9). You can:
- View it on any screen that shows GV9 (and GV8)
- Manually edit it if needed (e.g., starting fresh or correcting count)

### Flight History
All flights are logged to `/flights-history.csv` with date, time, and duration

The widget was designed to be put in the Top Bar

## Debug-Mode (when placed on 1/1 or 1/2 sized widget)
![image](https://github.com/user-attachments/assets/db12198d-813b-4d3b-801f-aeec3db4ca02)

### To change the existing number of flight, edit the value of GV9 (and GV8 if the "use GV8" option is enabled)
![image](https://github.com/offer-shmuely/edgetx-x10-widgets/assets/7026911/9dd62b9c-b241-45ce-a547-6fdc93503d03)

![image](https://github.com/offer-shmuely/edgetx-x10-widgets/assets/7026911/5575fd2e-6a41-4e82-84f3-cf400484aa17)


