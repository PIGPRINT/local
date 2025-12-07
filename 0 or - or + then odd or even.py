num=int(input('Enter a number: '))
if num==0:
    print('The number is 0')
elif num>=0:
    if num%2==0:
        print('postive and even')
    else:
        print('positive and odd')
else:
    print("it is negative")

num1=int(input('Enter forst number: '))
num2=int(input('Enter sec number: '))
num3=int(input('Enter third number: '))
if num1==num2:
    if num1==num3:
        print('All three are euqal')
    else:
        print('2 are euqal')
elif num2==num1:
    if num2==num3:
        print('All three are euqal')
    else:
        print('2 are euqal')
elif num3==num1:
    if num3==num2:
        print('All three are euqal')
    else:
        print('2 are euqal')
else:
    print('Non are equal')

num4=int(input('Enter number: '))
if num4%7==0:
    print('It is divisble by 7')
else:
    print('It is not')

floor=int(input('Which floor you wanna go: '))
lift=5
if floor>lift:
    print('go up')
elif floor<lift:
    print('Go down')
else:
    print('open door')

num5=int(input('Enter a number:'))
if num5%3==0 and num5%5==0:
    print('FIZZ BUZZ')
elif num5%5==0:
    print('FIZZ')
elif num5%3==0:
    print('BUZZ')
else:
    print(num5)