#we can print dock string
def login():
    """
    this funvtion will return total sum
    """
print(login.__doc__)

# / garyo vanne float ma result aucha // garyo vanne int ma value dincha

#it dosent created new object it modifies the alredy existing
num1=[1,2,3,4]
num2=num1
num1+=num2
print(num1)
print(num2)

#it creates new object
num1=[1,2,3,4]
num2=num1
num1=num1+num2
print(num1)
print(num2)

#comparision operator
a=12
b=13
if a!=b and a%2==0:
    print("success")
else:
    print("failure")

student_name=['ram','shyam','abhishek','harishreeram']
user_name=input('enter a student name: ')
if user_name in student_name:
    print(f'{user_name} was found')
else:
    print(f'{user_name} not found')


student_name=['ram',12,'shyam','abhishek','harishreeram']
user_name=input('enter a student name: ')
if user_name not in student_name:
    print(f'true')
else:
    print(f'false')


name='ram'
print(id(name))