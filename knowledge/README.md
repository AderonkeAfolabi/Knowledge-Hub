# Talent Exchange

A Clarity smart contract for peer-to-peer skill sharing using time-based credits, enabling communities to exchange knowledge without traditional currency.

## Overview

Talent Exchange creates a time banking system where members trade skills using time credits instead of money. Every hour of teaching earns credits that can be spent learning from others, promoting equal value for all skills and fostering collaborative learning communities.

## Features

- **Time Credit Economy**: Every skill hour valued equally regardless of market rates
- **Reputation System**: 5-star ratings and verified session tracking
- **Multi-Skill Profiles**: Users can offer up to 20 different skills
- **Session Management**: Request, confirm, complete workflow with status tracking
- **Credit Transfer**: Automatic credit exchange upon session completion
- **Profile Analytics**: Track hours taught, learned, ratings, and total sessions
- **Starting Balance**: New users receive 10 free credits to begin

## Use Cases

- **Community Learning Networks**: Neighborhood skill-sharing circles
- **Corporate Training**: Internal knowledge exchange in companies
- **University Peer Tutoring**: Student-to-student learning programs
- **Maker Spaces**: Share technical skills in collaborative workshops
- **Language Exchange**: Trade language lessons without money
- **Retirement Communities**: Seniors sharing lifetime expertise
- **Immigrant Support**: Help newcomers learn new skills and integrate
- **Hobby Communities**: Photography, cooking, crafts enthusiasts

## How Time Banking Works

Traditional economy values skills differently (lawyer $300/hr vs tutor $20/hr). Time banking values all hours equally:

**Traditional Market:**
```
Lawyer: 1 hour = $300
Tutor: 1 hour = $20
Result: Unequal exchange, barriers to learning
```

**Time Banking:**
```
Lawyer teaches law: 1 hour = 1 credit
Tutor teaches math: 1 hour = 1 credit
Anyone: 1 hour teaching = 1 hour learning
Result: Equal value, barrier-free knowledge sharing
```

### Example Flow

**Alice (Designer) wants to learn Spanish from Bob (Teacher):**

1. Alice offers "Graphic Design" at 1 credit/hour
2. Bob offers "Spanish Tutoring" at 1 credit/hour  
3. Charlie books 5 hours with Alice, she earns 5 credits
4. Alice books 5 hours with Bob, spends her 5 credits
5. Everyone benefits equally regardless of "market value"

## Contract Functions

### Public Functions

#### `register-user`
Register as a new user in the skill-sharing platform.

**Parameters:**
- `display-name` (string-ascii 32): Your display name

**Returns:** Success boolean

**Grants:** 10 starting credits automatically

**Example:**
```clarity
(contract-call? .talent-exchange register-user "Alice Designer")
;; Returns: (ok true)
;; New user starts with 10 time credits
```

#### `add-skill`
Add a skill you can teach to your profile.

**Parameters:**
- `skill-name` (string-ascii 48): Skill title
- `category` (string-ascii 24): Skill category
- `hourly-rate` (uint): Credits per hour (typically u1)
- `description` (string-ascii 128): Skill description

**Returns:** Success boolean

**Example:**
```clarity
;; Add graphic design skill at 1 credit per hour
(contract-call? .talent-exchange add-skill
    "Adobe Photoshop Basics"
    "Design"
    u1
    "Learn photo editing, layers, masks, and basic design principles for beginners"
)
;; Returns: (ok true)
```

#### `request-session`
Request to learn a skill from another user.

**Parameters:**
- `teacher` (principal): Address of skill teacher
- `skill-name` (string-ascii 48): Skill to learn
- `duration` (uint): Session length in hours

**Returns:** Session ID (uint)

**Restrictions:** Must have enough credits, cannot request from yourself

**Example:**
```clarity
;; Request 3-hour Spanish lesson
(contract-call? .talent-exchange request-session
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Teacher
    "Spanish Conversational"
    u3  ;; 3 hours = 3 credits cost
)
;; Returns: (ok u0)  <- Session ID
```

#### `confirm-session`
Teacher confirms they'll provide the requested session.

**Parameters:**
- `session-id` (uint): Session to confirm

**Returns:** Success boolean

**Restrictions:** Only the teacher can confirm

**Example:**
```clarity
;; Teacher confirms session request
(contract-call? .talent-exchange confirm-session u0)
;; Returns: (ok true)
;; Session status changes to CONFIRMED
```

#### `complete-session`
Student marks session complete and rates the teacher.

**Parameters:**
- `session-id` (uint): Completed session
- `rating` (uint): Teacher rating (1-5 stars)

**Returns:** Success boolean

**Restrictions:** Only student can complete, must be confirmed session, rating 1-5

**Credits Transfer:** Student's credits → Teacher's credits

**Example:**
```clarity
;; Complete session and give 5-star rating
(contract-call? .talent-exchange complete-session u0 u5)
;; Returns: (ok true)
;; 3 credits transferred from student to teacher
;; Teacher's rating updated
;; Both users' stats updated
```

### Read-Only Functions

#### `get-user-profile`
Retrieves complete user profile and statistics.

**Parameters:**
- `user` (principal)

**Returns:** User profile object
```clarity
{
    display-name: (string-ascii 32),
    time-credits: uint,
    skills-taught: uint,
    skills-learned: uint,
    total-hours: uint,
    average-rating: uint,
    rating-count: uint,
    is-active: bool
}
```

**Example:**
```clarity
(contract-call? .talent-exchange get-user-profile tx-sender)
;; Returns: { display-name: "Alice Designer", time-credits: u12, 
;;           skills-taught: u8, skills-learned: u5, average-rating: u47, ... }
```

#### `get-skill-info`
Retrieves details about a specific skill offering.

**Parameters:**
- `user` (principal)
- `skill-name` (string-ascii 48)

**Returns:** Skill details object
```clarity
{
    category: (string-ascii 24),
    hourly-rate: uint,
    description: (string-ascii 128),
    total-sessions: uint
}
```

#### `get-session-info`
Retrieves session details and status.

**Parameters:**
- `session-id` (uint)

**Returns:** Session object
```clarity
{
    teacher: principal,
    student: principal,
    skill-name: (string-ascii 48),
    duration: uint,
    credit-cost: uint,
    status: uint,
    scheduled-time: uint,
    rating: (optional uint)
}
```

#### `get-user-skills`
Lists all skills a user offers.

**Parameters:**
- `user` (principal)

**Returns:** List of skill names (up to 20)

#### `get-user-sessions`
Lists all sessions a user is involved in.

**Parameters:**
- `user` (principal)

**Returns:** List of session IDs (up to 100)

#### `can-afford-session`
Checks if a student has enough credits for a session.

**Parameters:**
- `student` (principal)
- `teacher` (principal)
- `skill-name` (string-ascii 48)
- `duration` (uint)

**Returns:** Boolean (true if affordable)

**Example:**
```clarity
;; Check if you can afford 5-hour session
(contract-call? .talent-exchange can-afford-session
    tx-sender
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    "Python Programming"
    u5
)
;; Returns: (ok true)  <- You have enough credits
```

## Session Status Codes

| Code | Status | Description |
|------|--------|-------------|
| u1 | PENDING | Student requested, awaiting teacher confirmation |
| u2 | CONFIRMED | Teacher confirmed, session scheduled |
| u3 | COMPLETED | Session finished, credits transferred |
| u4 | CANCELLED | Session cancelled (not implemented) |

## Rating System

- **Scale**: 1-5 stars
- **Average Calculation**: Weighted average of all ratings
- **Display**: Average rating × 10 (e.g., 47 = 4.7 stars)
- **Impact**: Builds teacher reputation and trustworthiness

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u700 | err-owner-only | Only admin can perform action |
| u701 | err-not-found | User, skill, or session not found |
| u702 | err-insufficient-credits | Not enough credits for session |
| u703 | err-invalid-rating | Rating must be 1-5 |
| u704 | err-self-service | Cannot request session from yourself |
| u705 | err-already-completed | Session already completed |
| u706 | err-not-authorized | Not authorized for this action |
| u707 | err-invalid-parameters | Invalid input parameters |

## Complete Workflow Examples

### New User Journey

```clarity
;; 1. Alice registers
(contract-call? .talent-exchange register-user "Alice Designer")
;; Receives 10 starting credits

;; 2. Alice adds her skills
(contract-call? .talent-exchange add-skill
    "Graphic Design Fundamentals"
    "Design"
    u1
    "Learn Photoshop, Illustrator, and design principles"
)

(contract-call? .talent-exchange add-skill
    "Logo Design Workshop"
    "Design"
    u1
    "Create professional logos from concept to final delivery"
)

;; 3. Check profile
(contract-call? .talent-exchange get-user-profile tx-sender)
;; Shows: time-credits: u10, skills-taught: u0, skills-learned: u0

;; 4. View skills offered
(contract-call? .talent-exchange get-user-skills tx-sender)
;; Returns: ["Graphic Design Fundamentals", "Logo Design Workshop"]
```

### Teaching a Session

```clarity
;; Bob wants to learn design from Alice

;; 1. Bob checks if he can afford 2-hour session
(contract-call? .talent-exchange can-afford-session
    tx-sender
    'SP2J6ZY...  ;; Alice's address
    "Graphic Design Fundamentals"
    u2
)
;; Returns: (ok true)

;; 2. Bob requests session
(contract-call? .talent-exchange request-session
    'SP2J6ZY...  ;; Alice
    "Graphic Design Fundamentals"
    u2  ;; 2 hours
)
;; Returns: (ok u0)  <- Session ID
;; Session status: PENDING

;; 3. Alice sees request and confirms
(contract-call? .talent-exchange confirm-session u0)
;; Session status: CONFIRMED

;; 4. They meet and complete the session
;; 5. Bob completes and rates 5 stars
(contract-call? .talent-exchange complete-session u0 u5)
;; Bob: loses 2 credits, gains 1 skill learned, +2 hours
;; Alice: gains 2 credits, gains 1 skill taught, +2 hours, rating updated
;; Session status: COMPLETED
```

### Learning Journey

```clarity
;; Alice now wants to learn Spanish

;; 1. Find teacher - check Carlos's profile
(contract-call? .talent-exchange get-user-profile 'SP3FBR...)
;; Shows: average-rating: u48 (4.8 stars), skills-taught: u23

;; 2. Check Carlos's Spanish skill details
(contract-call? .talent-exchange get-skill-info 
    'SP3FBR...  ;; Carlos
    "Spanish Conversational"
)
;; Shows: hourly-rate: u1, total-sessions: u15

;; 3. Alice requests 5-hour course
(contract-call? .talent-exchange request-session
    'SP3FBR...
    "Spanish Conversational"
    u5
)
;; Returns: (ok u1)

;; 4. Carlos confirms
(contract-call? .talent-exchange confirm-session u1)

;; 5. After lessons, Alice completes and rates
(contract-call? .talent-exchange complete-session u1 u5)
;; Alice: 12 credits → 7 credits, learned Spanish
;; Carlos: gains 5 credits for teaching
```

### Building Reputation

```clarity
;; Tracking Alice's teaching journey

;; After 10 sessions with various ratings
(contract-call? .talent-exchange get-user-profile 'SP2J6ZY...)
;; Returns:
;; {
;;   display-name: "Alice Designer",
;;   time-credits: u15,
;;   skills-taught: u10,     ;; Taught 10 times
;;   skills-learned: u5,     ;; Learned 5 times
;;   total-hours: u25,       ;; 25 total hours (15 teaching + 10 learning)
;;   average-rating: u47,    ;; 4.7 stars average
;;   rating-count: u10,      ;; 10 ratings received
;;   is-active: true
;; }

;; Alice is now a trusted teacher with excellent reputation!
```

## Credit Economy Examples

### Balanced Exchange
```
Alice (Designer): Starts with 10 credits
- Teaches 8 hours design → Earns 8 credits → Balance: 18 credits
- Learns 8 hours Spanish → Spends 8 credits → Balance: 10 credits
Result: Balanced trading, sustainable
```

### Credit Accumulation
```
Bob (Developer): Starts with 10 credits
- Teaches 20 hours coding → Earns 20 credits → Balance: 30 credits
- Learns 5 hours cooking → Spends 5 credits → Balance: 25 credits
Result: Credits saved for future learning
```

### Community Support
```
Charlie (Retiree): Starts with 10 credits, low tech skills
- Learns 10 hours tech → Spends 10 credits → Balance: 0 credits
- Now stuck? NO! System gives starting credits
- Teaches gardening → Earns credits → Can learn more
Result: Everyone can participate
```

## Advantages Over Traditional Education

✅ **Barrier-Free Learning**: No money required, only time  
✅ **Equal Value**: All skills valued equally regardless of market  
✅ **Community Building**: Direct peer connections  
✅ **Skill Diversity**: Access to niche skills not in formal education  
✅ **Flexible Scheduling**: Peer-arranged sessions  
✅ **Reputation Verified**: On-chain rating history  
✅ **Reciprocal Value**: Teaching earns learning credits  

## Best Practices

### For Teachers:
1. **Clear Descriptions**: Write detailed skill descriptions
2. **Realistic Rates**: Standard 1 credit/hour maintains equality
3. **Confirm Quickly**: Respond to session requests promptly
4. **Quality Teaching**: Good ratings build reputation
5. **Offer Multiple Skills**: Diversify your teaching portfolio

### For Students:
1. **Check Ratings**: Review teacher reputation before booking
2. **Rate Honestly**: Fair ratings help community trust
3. **Manage Credits**: Balance teaching and learning
4. **Complete Sessions**: Mark sessions complete promptly
5. **Give Feedback**: Ratings help teachers improve

### For Community Managers:
1. **Promote Balance**: Encourage both teaching and learning
2. **Credit Events**: Award bonus credits for participation
3. **Skill Diversity**: Recruit teachers for high-demand skills
4. **Quality Standards**: Monitor ratings and mediate issues
5. **Onboard Newcomers**: Help new users add skills

## Security Considerations

- **No Self-Teaching**: Cannot request sessions from yourself
- **Credit Validation**: Checks sufficient balance before booking
- **Authorization Checks**: Only authorized parties can confirm/complete
- **Rating Limits**: 1-5 star range enforced
- **Immutable History**: All sessions and ratings on-chain
- **Profile Limits**: Max 20 skills, 100 sessions per user
- **Status Enforcement**: Proper session lifecycle required

## Limitations

- **No Credit Loans**: Cannot go negative on credits
- **No Refunds**: Completed sessions cannot be reversed
- **Fixed Rates**: Cannot dynamically adjust rates (set at creation)
- **No Cancellation**: Session cancellation not implemented
- **No Disputes**: No mediation system for conflicts
- **Single Rating**: Can only rate once per session

## Future Enhancements

- **Bonus Credits**: Admin can award credits for contributions
- **Group Sessions**: Multiple students in one session
- **Skill Verification**: Badges or certificates for expertise
- **Cancellation System**: Allow session cancellation with policies
- **Dispute Resolution**: Mediation for unsatisfactory sessions
- **Credit Gifting**: Transfer credits between users
- **Session Packages**: Bundle multiple sessions together
- **Recurring Sessions**: Schedule regular repeated sessions
- **Skill Categories**: Browse by category, advanced filtering
- **Endorsements**: Peer endorsements beyond ratings

## Real-World Deployment Examples

### Community Time Bank
```
Location: Portland Neighborhood
- 200 members offering skills
- Categories: Tech, cooking, music, language, repair, gardening
- Average: 5 hours taught/learned per member per month
- Result: Stronger community bonds, reduced service costs
```

### Corporate Learning
```
Company: Tech Startup (50 employees)
- Engineers teach junior devs, earn credits
- Spend credits learning design, marketing, business
- Result: Cross-functional knowledge, team building
```

### University Peer Tutoring
```
Campus: State University
- Students tutor each other across subjects
- No tutoring fees, just time exchange
- Result: Improved grades, study groups, friendships
```

## Integration Example

```clarity
;; Building a skill marketplace frontend

;; Get all available skills for browsing
(define-read-only (get-marketplace-skills (teacher-list (list 50 principal)))
    (map get-teacher-skills teacher-list)
)

;; Get teacher's complete skill set
(define-private (get-teacher-skills (teacher principal))
    (let
        (
            (profile (contract-call? .talent-exchange get-user-profile teacher))
            (skills (contract-call? .talent-exchange get-user-skills teacher))
        )
        {
            teacher: teacher,
            profile: profile,
            skills: skills
        }
    )
)
```

**Built to democratize education and foster skill-sharing communities. 🎓**