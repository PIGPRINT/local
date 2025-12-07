year=2025
month=11
day=24
print(year,month,day,sep='/')

for i in range(5):
    print(i,end='')


#conditional statement

#find number is positive or zero or negative using conditional statement
num=int(input("Enter a number: "))
if num>0:
 print('It is postive')
elif num==0:
 print('It is 0')
else:
 print(It is negative)

num=56
if num>=0  and num<=100:
  print('it is between 1 and 100')
else:
  print('it is not')


num=int(input("Enter a number: "))
if num%2==0:
 print('It is even')
else:
 print('it is odd')


num=float(input("Enter a marks: "))
if num>=90 and num<=100:
 print('A+')
elif num>=80 and num<=89:
 print('A+')
elif num>=70 and num<=79:
 print('B+')
elif num>=60 and num<=69:
 print('B')
elif num>=50 and num<=59:
 print('C+')
elif num>=40 and num<=49:
 print('D')
elif num<=39:
 print('E')
else:
 print('error, enter correct marks')


num=input("Enter: ")
num1=int(input("Enter a number: "))
num2=int(input("Enter a number: "))
if num=='+':
 result= num1+num2
 print(result)
elif num=='-':
 result= num1-num2
 print(result)
elif num=='*':
 result= num1*num2
 print(result)
else:
 result= num1/num2
 print(result)