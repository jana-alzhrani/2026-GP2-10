# Madad – Clothing Donation Application
Graduation Project – Group 10
King Saud University

## 1. Project Overview
Madad is an Android application that connects donors with verified beneficiaries to organize clothing donations in Saudi Arabia.

The system combines:
- Donation boxes with AI image verification
- Beneficiary verification by the administrator
- Item browsing, cart and requests with a seasonal limit
- Pickup and delivery tasks for couriers
- AI outfit recommendations

Madad aims to make clothing donation fair, transparent and organized, in alignment with Saudi Vision 2030.
___________________________________________________________________

## 2. Key Features
### 1. Donor
- Add donation boxes and items with images (saved as drafts first)
- AI image verification with Google Gemini: checks the image, detects the item type and writes a short description
- Choose the delivery method: self-delivery to the warehouse or pickup from the donor's location
- Confirm the delivery by scanning the warehouse barcode and track the donation status

### 2. Beneficiary
- Registration with social security proof, reviewed by the administrator
- Browse and filter the available items
- "Matching items": AI outfit recommendations on the item details page
- Cart and requests with a quota of 30 items every 90 days
- Pickup from the warehouse or delivery, and receipt confirmation by scanning the request barcode

### 3. Courier
- View available donor and beneficiary tasks
- Accept, complete or abandon a task

### 4. Administrator
- Review beneficiary registration requests (accept / reject with a reason)
- Manage beneficiaries and couriers (add, edit, delete)

### 5. AI Outfit Recommendation
- Type-aware embedding model trained on FashionCLIP image and text features
- Recommendation service on Google Cloud Run that computes the embedding of each new item
- Real-time ranking of the available items inside the application

___________________________________________________________________

## 3. Repository Structure
```
2026-GP2-10/
│
├── madad/                          # Flutter application (Release 2)
│   ├── lib/                        # Application pages and services
│   ├── assets/model/               # Files used for recommendations
│   └── functions/                  # Firebase Cloud Functions
│
├── Madad_Model/                    # AI outfit recommendation model
│   ├── 1_model_comparison/         # V2 vs V4 comparison
│   ├── 2_final_model/              # Final model notebook
│   ├── 3_recommendation_service/   # Cloud Run service
│   ├── 4_app_files/                # Files used by the app
│   └── 5_outputs/                  # Results and trained weights
│
├── README.md                       # Project documentation
└── AUTHORS.md                      # Contributors
```
Release 1 of the project: https://github.com/jana-alzhrani/2025-GP1-10

___________________________________________________________________

## 4. Technologies Used
- Frontend:
    Flutter (Dart)
    Material Design
    Firebase SDK

- Backend & Database:
    Firebase Firestore
    Firebase Authentication
    Firebase Storage
    Firebase Cloud Functions
    Google Cloud Run

- Artificial Intelligence:
    Google Gemini API (image verification and description)
    Python, PyTorch
    FashionCLIP
    FastAPI, Docker

- Other Tools:
    GitHub
    Jira
    Google Colab

___________________________________________________________________

## 5. AI Models Included (Release-2)

Inside Madad_Model:
- Type-aware outfit recommendation model (FashionCLIP)
- Comparison and training notebooks
- Recommendation service (FastAPI on Cloud Run)
- Results and trained weights

Inside the application:
- Google Gemini image verification

___________________________________________________________________

## 6. Application Screens

Includes:
- Welcome & Role Selection
- Login & OTP Verification
- Beneficiary Registration
- Donor Home Page
- Add Donation & Drafts
- My Donations
- Delivery Method
- Beneficiary Home Page
- Item Details & Matching Items
- Cart
- My Requests
- Courier Home Page
- Courier Tasks
- Admin Home Page
- Beneficiaries Management
- Couriers Management
- More & Profile

___________________________________________________________________

## 7. Installation & Run Instructions
Prerequisites:
- Flutter SDK
- Android Studio or VS Code
- Connected Android device or emulator

Steps to run:
```
git clone https://github.com/jana-alzhrani/2026-GP2-10.git
cd 2026-GP2-10/madad
flutter pub get
flutter run
```
No API keys are needed. They are stored as Firebase secrets and used only by the Cloud Functions.

___________________________________________________________________

## 8. Contributors
- Riyam Alrashed
- Sarah Alotaibi
- Lena Binfares
- Raghad Mohsen
- Jana Alzhrani

Supervised by
- Dr. Arwa Alhussain
