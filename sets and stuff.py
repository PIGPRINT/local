#Write a program to remove the item present at index 4 and add it to the 2nd position and
#at the end of the list.
#Items = [3,5,7,9,11,13]
items=[3,5,7,9,11,13]
items.insert(1,items.pop(4))
result=items
print(result)

#Write a code to find the intersection (common) of two sets and remove those
#elements from the first set.
#first_set = {23, 42, 65, 57, 78, 83, 29}
#second_set = {57, 83, 29, 67, 73, 43, 48}
first_set = {23, 42, 65, 57, 78, 83, 29}
second_set = {57, 83, 29, 67, 73, 43, 48}
common = first_set.intersection(second_set)
first_set = first_set.difference(common)    
print("Common:", common)
print("Updated first_set:", first_set)

#Write a code to checks if one set is a subset or superset of another set. If found,
#delete all elements from that set.
#first_set = {27, 43, 34}
#second_set = {34, 93, 22, 27, 43, 53, 48}
first_set = {27, 43, 34}
second_set = {34, 93, 22, 27, 43, 53, 48}
if first_set.issubset(second_set):
    first_set.clear()
    print("first_set deleted:", first_set)
elif second_set.issubset(first_set):
    second_set.clear()
    print("second_set deleted:", second_set)
else:
    print("No subset or superset found")

#Write a code to get all values from the dictionary and add them to a list but don’t
#add duplicates
#month = {'jan': 47, 'feb': 52, 'march': 47, 'April': 44, 'May': 52, 'June': 53, 'july': 54,
#'Aug': 44, 'Sept': 54}
month = {'jan':47,'feb':52,'march':47,'April':44,'May':52,'June':53,'july':54,'Aug':44,'Sept':54}

result=list(set(month.values()))
print(result)

#5
sample_list=[87,45,41,65,94,41,99,94]
sample_list=list(set(sample_list))
t=tuple(sample_list)
print(t)
print(min(t),max(t))

#6
#7
club_A={"Alice","Bob","Charlie"}
club_B={"David","Eve","Bob"}

if club_A.intersection(club_B):
    print("There is an overlap!")
else:
    print("No overlap between clubs.")

#9
student={"name":"Ram","course":"Science","grade":70}
valid_courses={"Science","Math","Computer"}
min_grades={"Science":60,"Math":65,"Computer":55}

c=student["course"]

if c not in valid_courses:
    print("Invalid course.")
elif student["grade"] < min_grades[c]:
    print(f"Grade too low for {c}.")
else:
    print(f"{student['name']} approved for {c}.")

#10
required_tasks={"Email","Report","Meeting"}
completed_tasks={"Email","Report"}

if required_tasks.issubset(completed_tasks):
    print("All tasks done!")
else:
    print("Some tasks pending.")

#11
contacts={"Ram":"ram@gmail.com","Sita":"sita@gmail.com"}

name=input("Enter name: ")
if name in contacts:
    print("Email:",contacts[name])
else:
    print("Contact not found.")

#12
shopping_list={"Milk","Bread","Eggs"}
bought={"Bread","Eggs"}

remaining=shopping_list-bought

if remaining:
    print("Still need to buy:",remaining)
else:
    print("Shopping complete!")

#13
class_list=["ram","sita","laxman"]
new_student="ram"

if new_student not in class_list:
    class_list.append(new_student)
    print("Added ram.")
else:
    print("ram is already in class.")

#14
votes=["Blue","Red","Blue","Green","Blue"]
c=votes.count("Blue")

if c>=3:
    print("Blue wins!")
else:
    print("Blue did not win.")

#15
grades={"Ram":92,"Sita":88}
student="Laxman"

if student in grades:
    print(f"{student}'s grade is {grades[student]}.")
else:
    print(f"Grade not available for {student}.")

##16
student={"name":"Riya","course":"Robotics","grade":9}

valid={"Creative Writing","Robotics","Digital Art"}
course=student["course"]

if course not in valid:
    print(f"{student['name']} selected an invalid course.")
elif student["grade"]<9:
    print(f"{student['name']} is not eligible for {course} (grade too low).")
elif course=="Robotics" and student["grade"]==9:
    print(f"{student['name']} is not eligible for {course} (grade too low).")
else:
    print(f"{student['name']} is approved for {course}.")

#17
applicant={"name":"Priya","skills":["Java","SQL"],"experience_years":1}
required_skills={"Python","Java"}

skill_ok = bool(required_skills.intersection(applicant["skills"]))

if skill_ok and applicant["experience_years"]>=2:
    print("Priya qualifies.")
else:
    print("Priya does not qualify.")

#18
banned_items={"scissors","knife","lighter"}

weight=float(input("Weight: "))
item=input("Item: ").lower()

if weight<=7 and item not in banned_items:
    print("Bag accepted.")
else:
    print("Bag not allowed.")

#18
banned_items={"scissors","knife","lighter"}

weight=float(input("Weight: "))
item=input("Item: ").lower()

if weight<=7 and item not in banned_items:
    print("Bag accepted.")
else:
    print("Bag not allowed.")

#19
group1={"Ram","Shyam","Hari"}
group2={"Sita","Hari","Gita"}

if group1.isdisjoint(group2):
    print("Groups are OK – no overlap.")
else:
    print("Warning: Groups share at least one student!")

#20
salary={"ram":5000,"shyam":6000,"hari":7000}
salary["shyam"]=8500
print(salary)

#21
riya={"bread","butter","jam","tea"}
anjali={"butter","jam","coffee","eggs"}

result = riya - anjali

if result:
    print("Riya has extra items:",result)
else:
    print("Riya has no extra items.")

#22
alice_items={"milk","bread"}
bob_items={"apple","juice","bread"}

if alice_items.isdisjoint(bob_items):
    print("They picked completely different items.")
else:
    print("They have some common items.")

